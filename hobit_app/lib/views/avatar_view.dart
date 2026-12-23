import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/screen_fit.dart';
import '../data/repositories/avatar_repository.dart';
import '../viewmodels/avatar_viewmodel.dart';
import 'widgets/avatar_painter.dart';
import 'widgets/common.dart';
import 'widgets/hobit_avatar.dart';

Future<void> openAvatar(BuildContext context) => Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (c) => AvatarViewModel(c.read<AvatarRepository>()),
          child: const AvatarView(),
        ),
      ),
    );

/// Put together your own avatar: pick a part, then tap how it should look.
class AvatarView extends StatelessWidget {
  const AvatarView({super.key});

  Future<void> _save(BuildContext context, AvatarViewModel vm) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await vm.save();
    navigator.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Your avatar is saved')));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AvatarViewModel>();
    final header = ScreenHeader(
      title: 'Your avatar.',
      subtitle: 'Duo friends will see it too.',
      onBack: () => Navigator.pop(context),
    );
    // Small upright phones need the height for the choices.
    final short = MediaQuery.sizeOf(context).height < 700;
    final preview = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Preview(vm: vm, size: short ? 124 : 184),
        SizedBox(height: context.fit(6, 2)),
        TextButton.icon(
          onPressed: vm.surprise,
          icon: const Icon(Icons.shuffle, size: 18),
          label: const Text('Surprise me'),
        ),
      ],
    );
    final save = PrimaryButton(label: 'Save avatar', onPressed: () => _save(context, vm));

    return Scaffold(
      body: SafeArea(
        child: context.isCompact
            ? Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          header,
                          Expanded(child: Center(child: FittedBox(child: preview))),
                          save,
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          _PartTabs(vm: vm),
                          const SizedBox(height: 8),
                          Expanded(child: _Options(vm: vm)),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  children: [
                    header,
                    const SizedBox(height: 20),
                    preview,
                    const SizedBox(height: 12),
                    _PartTabs(vm: vm),
                    const SizedBox(height: 14),
                    Expanded(child: _Options(vm: vm)),
                    const SizedBox(height: 12),
                    save,
                  ],
                ),
              ),
      ),
    );
  }
}

/// The big avatar; it jumps for joy when it appears and on every change.
class _Preview extends StatelessWidget {
  const _Preview({required this.vm, required this.size});

  final AvatarViewModel vm;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Preview of your avatar',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AvatarPainter.accentOf(vm.draft.color).withValues(alpha: 0.28),
        ),
        child: HobitAvatar(
          avatar: vm.draft,
          size: size * 0.82,
          live: true,
          greets: true,
          cheers: vm.changes,
          cheerOnTap: true,
        ),
      ),
    );
  }
}

class _PartTabs extends StatelessWidget {
  const _PartTabs({required this.vm});

  final AvatarViewModel vm;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final part in AvatarPart.values)
            Semantics(
              button: true,
              selected: part == vm.part,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => vm.showPart(part),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: context.fit(10, 8)),
                  decoration: BoxDecoration(
                    color: part == vm.part ? context.colors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    part.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: part == vm.part ? context.colors.onPrimary : context.colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Options extends StatelessWidget {
  const _Options({required this.vm});

  final AvatarViewModel vm;

  @override
  Widget build(BuildContext context) {
    return GridView.extent(
      maxCrossAxisExtent: 92,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: [
        for (final (:label, :avatar) in vm.options)
          Semantics(
            button: true,
            selected: avatar == vm.draft,
            label: '${vm.part.label}: $label',
            child: GestureDetector(
              onTap: () => vm.choose(avatar),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: context.colors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    width: 2.5,
                    color: avatar == vm.draft ? context.colors.primary : Colors.transparent,
                  ),
                ),
                child: LayoutBuilder(
                  builder: (_, box) => HobitAvatar(avatar: avatar, size: box.maxWidth),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
