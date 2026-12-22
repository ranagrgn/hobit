import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dates.dart';
import '../core/screen_fit.dart';
import '../data/repositories/avatar_repository.dart';
import '../models/buddy.dart';
import '../models/habit.dart';
import '../viewmodels/home_viewmodel.dart';
import 'add_habit/add_habit_view.dart';
import 'avatar_view.dart';
import 'widgets/add_habit_button.dart';
import 'widgets/common.dart';
import 'widgets/habit_tile.dart';
import 'widgets/hobit_avatar.dart';
import 'widgets/quote_line.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  /// Content width from which Home uses two columns
  /// (phone in landscape, tablets): status on the left, habits on the right.
  static const _wideBreakpoint = 640.0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, box) {
          final header = _headerChildren(context, vm);
          final habitsSection = _habitsChildren(context, vm);

          if (box.maxWidth < _wideBreakpoint) {
            return _refreshable(
              context,
              vm,
              ListView(
                padding: context.fit(const EdgeInsets.fromLTRB(24, 24, 24, 24), const EdgeInsets.fromLTRB(20, 10, 20, 16)),
                children: [...header, SizedBox(height: context.fit(24, 8)), ...habitsSection],
              ),
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: ListView(
                  padding: context.fit(const EdgeInsets.fromLTRB(24, 24, 12, 24), const EdgeInsets.fromLTRB(20, 10, 10, 16)),
                  children: header,
                ),
              ),
              Expanded(
                flex: 6,
                child: _refreshable(
                  context,
                  vm,
                  ListView(
                    padding: context.fit(const EdgeInsets.fromLTRB(12, 24, 24, 24), const EdgeInsets.fromLTRB(10, 10, 20, 16)),
                    children: habitsSection,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The list can be pulled to refresh; the add button stays below it, so a
  /// long list never hides it.
  Widget _refreshable(BuildContext context, HomeViewModel vm, Widget list) {
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: vm.refresh,
            child: list,
          ),
        ),
        Padding(
          padding: context.fit(
            const EdgeInsets.fromLTRB(24, 8, 24, 14),
            const EdgeInsets.fromLTRB(10, 6, 20, 10),
          ),
          child: AddHabitButton(onPressed: () => openAddHabit(context)),
        ),
      ],
    );
  }

  /// Title, date, week strip, offline banner, duo invitations, progress card.
  List<Widget> _headerChildren(BuildContext context, HomeViewModel vm) {
    return [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // One line next to the avatar, also with large text.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'A little better, daily.',
                    style: TextStyle(
                      fontSize: context.fit(28, 22),
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                SizedBox(height: context.fit(4, 2)),
                Text(
                  AppDates.longDate(vm.selectedDay),
                  style: TextStyle(fontSize: context.fit(13, 12), color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // A new day starts a new count, which is nothing to cheer about.
          _MyAvatar(key: ValueKey(vm.selectedDay), doneCount: vm.doneCount),
        ],
      ),
      SizedBox(height: context.fit(20, 10)),
      _DayStrip(vm: vm),
      SizedBox(height: context.fit(18, 10)),
      if (vm.syncError != null) ...[
        SyncBanner(message: vm.syncError!),
        SizedBox(height: context.fit(14, 10)),
      ],
      for (final invite in vm.incomingInvites) ...[
        _InviteCard(vm: vm, invite: invite),
        SizedBox(height: context.fit(14, 10)),
      ],
      _ProgressCard(vm: vm),
    ];
  }

  /// "Your habits" heading and the habit list (or empty state).
  List<Widget> _habitsChildren(BuildContext context, HomeViewModel vm) {
    final habits = vm.dueHabits;
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              'Your habits',
              style: TextStyle(fontSize: context.fit(20, 16), fontWeight: FontWeight.w600),
            ),
          ),
          if (habits.isNotEmpty)
            Text(
              '${vm.doneCount} / ${vm.dueCount} done',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
        ],
      ),
      SizedBox(height: context.fit(12, 8)),
      if (habits.isEmpty)
        _EmptyState(hasAnyHabit: vm.hasAnyHabit)
      else
        for (final h in habits) ...[
          Dismissible(
            key: ValueKey('habit-${vm.tileKey(h)}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.delete_outline, color: Colors.white),
            ),
            confirmDismiss: (_) => _confirmDelete(context, h),
            onDismissed: (_) => _delete(context, vm, h),
            child: HabitTile(
              habit: h,
              animateIn: vm.justMoved(h),
              done: vm.isDone(h),
              enabled: !vm.isFuture,
              duoText: vm.duoInfo(h)?.text,
              duoAvatar: vm.duoInfo(h)?.avatar,
              friendDone: vm.duoInfo(h)?.friendDone ?? false,
              target: vm.targetOf(h),
              count: vm.countOf(h),
              onIncrement: () => vm.increment(h),
              onDecrement: () => vm.decrement(h),
              onToggle: () => vm.toggle(h),
              onLongPress: () => _showHabitOptions(context, vm, h),
            ),
          ),
          SizedBox(height: context.fit(10, 8)),
        ],
      if (habits.isNotEmpty && !context.isCompact)
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Text(
            'Tip: swipe left to delete, tap ⋯ to edit.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ),
      if (vm.comingUp.isNotEmpty) ...[
        SizedBox(height: context.fit(18, 10)),
        const FieldLabel('Coming up'),
        for (final (:habit, :date) in vm.comingUp) ...[
          _ComingUpRow(habit: habit, date: date, onTap: () => vm.selectDay(date)),
          const SizedBox(height: 6),
        ],
      ],
    ];
  }

  Future<void> _showHabitOptions(BuildContext context, HomeViewModel vm, Habit habit) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  habit.title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  habit.repeat == HabitRepeat.once
                      ? habit.subtitle
                      : '${habit.subtitle} · since ${AppDates.shortDate(habit.startDate)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
                title: const Text('Edit habit'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  openAddHabit(context, existing: habit);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.error),
                title: const Text('Delete habit', style: TextStyle(color: AppColors.error)),
                subtitle: const Text('Removes it from your list and cancels its reminders'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final ok = await _confirmDelete(context, habit);
                  if (ok && context.mounted) await _delete(context, vm, habit);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, Habit habit) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text(
          habit.buddyId == null
              ? '"${habit.title}" and its reminders will be removed.'
              : '"${habit.title}" will be removed and your duo streak will end.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _delete(BuildContext context, HomeViewModel vm, Habit habit) async {
    final messenger = ScaffoldMessenger.of(context);
    await vm.delete(habit);
    messenger.showSnackBar(
      SnackBar(
        content: Text('"${habit.title}" deleted'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppColors.secondary,
          onPressed: () => vm.undoDelete(habit),
        ),
      ),
    );
  }
}

/// My avatar in the corner of Home; tapping it opens the editor. It is happy
/// about every finished habit.
class _MyAvatar extends StatelessWidget {
  const _MyAvatar({super.key, required this.doneCount});

  final int doneCount;

  @override
  Widget build(BuildContext context) {
    final avatar = context.watch<AvatarRepository>().avatar;
    return Semantics(
      button: true,
      label: avatar == null ? 'Make your avatar' : 'Change your avatar',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => openAvatar(context),
        child: HobitAvatar(
          avatar: avatar,
          size: context.fit(52, 44),
          live: true,
          cheers: doneCount,
        ),
      ),
    );
  }
}

/// A monthly or one-time habit waiting for its day; tapping it opens that day.
class _ComingUpRow extends StatelessWidget {
  const _ComingUpRow({required this.habit, required this.date, required this.onTap});

  final Habit habit;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(
                habit.repeat == HabitRepeat.monthly ? Icons.event_repeat : Icons.event,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppDates.mediumDate(date),
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InviteCard extends StatefulWidget {
  const _InviteCard({required this.vm, required this.invite});

  final HomeViewModel vm;
  final Buddy invite;

  @override
  State<_InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends State<_InviteCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String doneMessage) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(doneMessage)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Something went wrong. Check your connection.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.vm.inviterName(widget.invite);
    final title = widget.invite.habitTitle;
    return AppCard(
      color: AppColors.sage,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.group_add_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$name invited you to “$title” together',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Check in every day to grow a shared duo streak.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() => widget.vm.declineInvite(widget.invite), 'Invitation declined'),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'Accept',
                  loading: _busy,
                  onPressed: () => _run(
                    () => widget.vm.acceptInvite(widget.invite),
                    '“$title” added. Good luck, duo!',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.vm});

  final HomeViewModel vm;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -200) vm.shiftWeek(1);
        if (v > 200) vm.shiftWeek(-1);
      },
      child: Row(
        children: [
          for (final day in vm.weekDays)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: _DayCell(
                  day: day,
                  selected: AppDates.isSameDay(day, vm.selectedDay),
                  isToday: AppDates.isSameDay(day, vm.today),
                  onTap: () => vm.selectDay(day),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: AppDates.longDate(day),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: context.fit(64, 52),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.card,
            borderRadius: BorderRadius.circular(12),
            border: isToday && !selected ? Border.all(color: AppColors.primary) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                AppDates.weekdayShort[day.weekday - 1],
                style: TextStyle(fontSize: 11, color: selected ? Colors.white70 : AppColors.textSecondary),
              ),
              SizedBox(height: context.fit(4, 2)),
              Text(
                '${day.day}',
                style: TextStyle(fontSize: context.fit(16, 15), fontWeight: FontWeight.w600, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.vm});

  final HomeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final label = vm.isToday ? "TODAY'S PROGRESS" : AppDates.shortDate(vm.selectedDay).toUpperCase();
    return AppCard(
      color: AppColors.primary,
      padding: context.fit(const EdgeInsets.all(18), const EdgeInsets.all(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: context.fit(11, 10),
              letterSpacing: 0.6,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
          SizedBox(height: context.fit(8, 4)),
          Text(
            vm.progressTitle,
            style: TextStyle(fontSize: context.fit(24, 18), fontWeight: FontWeight.w700, color: Colors.white),
          ),
          SizedBox(height: context.fit(4, 2)),
          Text(
            vm.progressMessage,
            style: TextStyle(fontSize: context.fit(13, 12), color: Colors.white70),
          ),
          SizedBox(height: context.fit(14, 10)),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: vm.progress),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation(Colors.white),
              ),
            ),
          ),
          SizedBox(height: context.fit(14, 10)),
          const QuoteLine(),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasAnyHabit});

  final bool hasAnyHabit;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: context.fit(const EdgeInsets.symmetric(vertical: 28, horizontal: 20), const EdgeInsets.symmetric(vertical: 18, horizontal: 16)),
      child: Column(
        children: [
          const Icon(Icons.spa_outlined, size: 36, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            hasAnyHabit ? 'Nothing planned for this day' : 'No habits yet',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            hasAnyHabit
                ? 'Pick another day or add a new habit.'
                : 'Start small: add your first habit below.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
