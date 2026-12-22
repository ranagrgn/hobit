import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/app_colors.dart';
import '../../models/friend.dart';
import '../../viewmodels/add_habit_viewmodel.dart';
import '../widgets/common.dart';

/// Finds a friend by name, @nickname or email. When nobody matches, it offers
/// to send that person an invitation message instead of showing an error.
class FriendPicker extends StatefulWidget {
  const FriendPicker({super.key});

  @override
  State<FriendPicker> createState() => _FriendPickerState();
}

class _FriendPickerState extends State<FriendPicker> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _pick(AddHabitViewModel vm, Friend friend) {
    FocusScope.of(context).unfocus();
    _text.clear();
    vm.pickFriend(friend);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AddHabitViewModel>();
    final friend = vm.friend;
    if (friend != null) {
      return AppCard(
        padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
        child: _FriendRow(
          friend: friend,
          trailing: IconButton(
            tooltip: 'Remove friend',
            onPressed: () => vm.pickFriend(null),
            icon: const Icon(Icons.close, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _text,
          autocorrect: false,
          textInputAction: TextInputAction.search,
          onChanged: vm.setFriendQuery,
          onSubmitted: (_) => vm.searchFriend(),
          decoration: InputDecoration(
            hintText: 'Name, @nickname or email',
            prefixIcon: const Icon(Icons.group_outlined, color: AppColors.primary),
            suffixIcon: vm.isSearchingFriend
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    ),
                  )
                : null,
          ),
        ),
        if (vm.friendMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            vm.friendMessage!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
          ),
        ],
        for (final f in vm.friendResults) ...[
          const SizedBox(height: 8),
          Material(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _pick(vm, f),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: _FriendRow(
                  friend: f,
                  trailing: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                ),
              ),
            ),
          ),
        ],
        if (vm.friendNotFound != null) ...[
          const SizedBox(height: 8),
          _InviteCard(query: vm.friendNotFound!, message: vm.inviteText),
        ],
      ],
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({required this.friend, required this.trailing});

  final Friend friend;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: AppColors.secondary,
          child: Text(
            friend.name.isEmpty ? '?' : friend.name.characters.first.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.primary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                friend.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
              if (friend.nickname != null)
                Text(
                  friend.handle,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
            ],
          ),
        ),
        trailing,
      ],
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.query, required this.message});

  final String query;
  final String message;

  Future<void> _share(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    // iPhones and iPads need to know which button opened the share sheet.
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: message,
          sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: message));
      messenger.showSnackBar(const SnackBar(content: Text('Invitation copied')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.sage,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No hobit account found for “$query”.',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Check the spelling, or send them a link to join. '
            'You can add them once they have an account.',
            style: TextStyle(fontSize: 13, height: 1.35),
          ),
          const SizedBox(height: 10),
          Builder(
            builder: (buttonContext) => OutlinedButton.icon(
              onPressed: () => _share(buttonContext),
              icon: const Icon(Icons.ios_share, size: 18),
              label: const Text('Send invite link'),
            ),
          ),
        ],
      ),
    );
  }
}
