import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dates.dart';
import '../core/habit_stats.dart';
import '../viewmodels/calendar_viewmodel.dart';
import 'widgets/common.dart';

class CalendarView extends StatelessWidget {
  const CalendarView({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalendarViewModel>();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          ScreenHeader(
            title: 'Your calendar',
            subtitle: 'Every check-in counts.',
            onBack: onBack,
          ),
          const SizedBox(height: 20),
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous month',
                      onPressed: vm.previousMonth,
                      icon: const Icon(Icons.chevron_left, color: AppColors.primary),
                    ),
                    Expanded(
                      child: Text(
                        vm.monthTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      onPressed: vm.nextMonth,
                      icon: const Icon(Icons.chevron_right, color: AppColors.primary),
                    ),
                  ],
                ),
                if (!vm.isCurrentMonth)
                  TextButton(onPressed: vm.goToToday, child: const Text('Back to this month')),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final d in AppDates.weekdayShort)
                      Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 4,
                  children: [
                    for (final day in vm.cells)
                      day == null
                          ? const SizedBox.shrink()
                          : _CalendarDay(
                              day: day,
                              status: vm.statusOf(day),
                              isToday: vm.isToday(day),
                            ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const AppCard(
            child: Wrap(
              spacing: 20,
              runSpacing: 10,
              children: [
                _Legend(color: AppColors.primary, label: 'Daily goal met'),
                _Legend(color: AppColors.sage, label: 'Some done'),
                _Legend(color: Colors.transparent, label: 'Today', outlined: true),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '${vm.perfectDays}',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  vm.perfectDays == 1
                      ? 'day with all habits complete'
                      : 'days with all habits complete',
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({required this.day, required this.status, required this.isToday});

  final DateTime day;
  final DayStatus status;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final complete = status == DayStatus.complete;
    final partial = status == DayStatus.partial;
    final statusText = switch (status) {
      DayStatus.complete => 'all habits done',
      DayStatus.partial => 'some habits done',
      DayStatus.missed => 'no habits done',
      DayStatus.noHabits => 'no habits due',
    };
    return Semantics(
      label: '${AppDates.longDate(day)}, $statusText',
      child: Center(
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: complete
                ? AppColors.primary
                : partial
                    ? AppColors.sage
                    : Colors.transparent,
            border: isToday ? Border.all(color: AppColors.primary, width: 1.6) : null,
          ),
          child: Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: complete || isToday ? FontWeight.w700 : FontWeight.w500,
              color: complete ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.outlined = false});

  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: outlined ? Border.all(color: AppColors.primary, width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
