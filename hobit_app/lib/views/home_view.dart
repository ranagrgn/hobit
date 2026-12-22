import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dates.dart';
import '../models/buddy.dart';
import '../models/habit.dart';
import '../viewmodels/home_viewmodel.dart';
import 'add_habit/add_habit_view.dart';
import 'widgets/common.dart';
import 'widgets/habit_tile.dart';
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
          final header = _headerChildren(vm);
          final habitsSection = _habitsChildren(context, vm);

          if (box.maxWidth < _wideBreakpoint) {
            return _refreshable(
              vm,
              ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                children: [...header, const SizedBox(height: 8), ...habitsSection],
              ),
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 10, 16),
                  children: header,
                ),
              ),
              Expanded(
                flex: 6,
                child: _refreshable(
                  vm,
                  ListView(
                    padding: const EdgeInsets.fromLTRB(10, 10, 20, 16),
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

  Widget _refreshable(HomeViewModel vm, Widget list) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: vm.refresh,
      child: list,
    );
  }

  /// Title, date, week strip, offline banner, duo invitations, progress card.
  List<Widget> _headerChildren(HomeViewModel vm) {
    return [
      const Text(
        'A little better, daily.',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: AppColors.primary,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        AppDates.longDate(vm.selectedDay),
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      const SizedBox(height: 10),
      _DayStrip(vm: vm),
      const SizedBox(height: 10),
      if (vm.syncError != null) ...[
        SyncBanner(message: vm.syncError!),
        const SizedBox(height: 10),
      ],
      for (final invite in vm.incomingInvites) ...[
        _InviteCard(vm: vm, invite: invite),
        const SizedBox(height: 10),
      ],
      _ProgressCard(vm: vm),
    ];
  }

  /// "Your habits" heading, the habit list (or empty state) and the add button.
  List<Widget> _habitsChildren(BuildContext context, HomeViewModel vm) {
    final habits = vm.dueHabits;
    return [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Your habits',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          if (habits.isNotEmpty)
            Text(
              '${vm.doneCount} / ${vm.dueCount} done',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          // Always near the top, so a long list never hides it.
          IconButton(
            tooltip: 'Add habit',
            style: IconButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 40),
              alignment: Alignment.centerRight,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => openAddHabit(context),
            icon: const Icon(Icons.add_circle, size: 28, color: AppColors.primary),
          ),
        ],
      ),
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
              target: vm.targetOf(h),
              count: vm.countOf(h),
              onIncrement: () => vm.increment(h),
              onDecrement: () => vm.decrement(h),
              onToggle: () => vm.toggle(h),
              onLongPress: () => _showHabitOptions(context, vm, h),
            ),
          ),
          const SizedBox(height: 8),
        ],
      if (habits.isEmpty) ...[
        const SizedBox(height: 10),
        PrimaryButton(
          label: 'Add habit',
          leading: Icons.add,
          onPressed: () => openAddHabit(context),
        ),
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
                  '${habit.subtitle} · since ${AppDates.shortDate(habit.startDate)}',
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
          height: 52,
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
              const SizedBox(height: 2),
              Text(
                '${day.day}',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: fg),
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            vm.progressTitle,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            vm.progressMessage,
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 10),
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
          const SizedBox(height: 10),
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
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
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
