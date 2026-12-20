import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dates.dart';
import '../models/habit.dart';
import '../viewmodels/home_viewmodel.dart';
import 'add_habit/add_habit_view.dart';
import 'widgets/common.dart';
import 'widgets/habit_tile.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final habits = vm.dueHabits;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: vm.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          children: [
            const Text(
              'A little better, daily.',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppDates.longDate(vm.selectedDay),
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            _DayStrip(vm: vm),
            const SizedBox(height: 18),
            if (vm.syncError != null) ...[
              SyncBanner(message: vm.syncError!),
              const SizedBox(height: 14),
            ],
            _ProgressCard(vm: vm),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Your habits',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                ),
                if (habits.isNotEmpty)
                  Text(
                    '${vm.doneCount} / ${vm.dueCount} done',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (habits.isEmpty)
              _EmptyState(hasAnyHabit: vm.hasAnyHabit)
            else
              for (final h in habits) ...[
                HabitTile(
                  habit: h,
                  done: vm.isDone(h),
                  enabled: !vm.isFuture,
                  onToggle: () => vm.toggle(h),
                  onLongPress: () => _showHabitOptions(context, vm, h),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Add habit',
              leading: Icons.add,
              onPressed: () => openAddHabit(context),
            ),
          ],
        ),
      ),
    );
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
                leading: const Icon(Icons.archive_outlined, color: AppColors.error),
                title: const Text('Archive habit'),
                subtitle: const Text('Hides it and cancels its reminders'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final ok = await _confirmArchive(context, habit);
                  if (ok) {
                    await vm.archive(habit);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('"${habit.title}" archived')),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmArchive(BuildContext context, Habit habit) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Archive habit?'),
        content: Text('"${habit.title}" will be removed from your daily list.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Archive')),
        ],
      ),
    );
    return result ?? false;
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
          height: 64,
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
              const SizedBox(height: 4),
              Text(
                '${day.day}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg),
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
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            vm.progressTitle,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            vm.progressMessage,
            style: const TextStyle(fontSize: 13, color: Colors.white70),
          ),
          const SizedBox(height: 14),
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
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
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
