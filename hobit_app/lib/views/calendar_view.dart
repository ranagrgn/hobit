import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_dates.dart';
import '../core/habit_stats.dart';
import '../core/screen_fit.dart';
import '../viewmodels/calendar_viewmodel.dart';
import 'widgets/common.dart';
import 'widgets/motion.dart';

class CalendarView extends StatelessWidget {
  const CalendarView({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalendarViewModel>();
    final header = ScreenHeader(
      title: 'Your calendar',
      subtitle: 'Every check-in counts.',
      onBack: onBack,
    );

    return SafeArea(
      bottom: false,
      child: context.isCompact
          ? _sideBySide(vm, header)
          : ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: staggered([
                header,
                const SizedBox(height: 20),
                AppCard(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                  child: Column(
                    children: [
                      _MonthSwitcher(vm: vm),
                      if (!vm.isCurrentMonth) _BackToToday(vm: vm),
                      const SizedBox(height: 6),
                      _MonthGrid(vm: vm),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const AppCard(child: _Legends()),
                const SizedBox(height: 22),
                _PerfectDays(count: vm.perfectDays),
              ]),
            ),
    );
  }

  /// Phone on its side: the month fills the height on the left, everything
  /// else is on the right, so nothing has to scroll.
  Widget _sideBySide(CalendarViewModel vm, Widget header) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 6,
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: _MonthGrid(vm: vm, fillHeight: true),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 4,
            // Only scrolls when the phone uses very large text.
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  header,
                  const SizedBox(height: 10),
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _MonthSwitcher(vm: vm),
                  ),
                  if (!vm.isCurrentMonth) Center(child: _BackToToday(vm: vm)),
                  const SizedBox(height: 10),
                  const AppCard(child: _Legends()),
                  const SizedBox(height: 10),
                  _PerfectDays(count: vm.perfectDays),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSwitcher extends StatelessWidget {
  const _MonthSwitcher({required this.vm});

  final CalendarViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous month',
          onPressed: vm.previousMonth,
          icon: Icon(Icons.chevron_left, color: context.colors.primary),
        ),
        Expanded(
          child: Text(
            vm.monthTitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: context.fit(17, 15), fontWeight: FontWeight.w500),
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          onPressed: vm.nextMonth,
          icon: Icon(Icons.chevron_right, color: context.colors.primary),
        ),
      ],
    );
  }
}

class _BackToToday extends StatelessWidget {
  const _BackToToday({required this.vm});

  final CalendarViewModel vm;

  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: vm.goToToday, child: const Text('Back to this month'));
  }
}

/// Weekday letters and the days. With [fillHeight] the weeks share the
/// available height, otherwise every day is a square.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.vm, this.fillHeight = false});

  final CalendarViewModel vm;
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final weekdays = Row(
      children: [
        for (final d in AppDates.weekdayShort)
          Expanded(
            child: Text(
              d,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: context.colors.textSecondary),
            ),
          ),
      ],
    );
    final days = [
      for (final (i, day) in vm.cells.indexed)
        day == null
            ? const SizedBox.shrink()
            : _PopIn(
                // Again for every month.
                key: ValueKey(day),
                order: i ~/ 7 + i % 7,
                child: _CalendarDay(day: day, status: vm.statusOf(day), isToday: vm.isToday(day)),
              ),
    ];

    if (!fillHeight) {
      return Column(
        children: [
          weekdays,
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 4,
            children: days,
          ),
        ],
      );
    }

    return Column(
      children: [
        weekdays,
        const SizedBox(height: 4),
        for (var week = 0; week < days.length; week += 7)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = week; i < week + 7; i++)
                  Expanded(child: i < days.length ? days[i] : const SizedBox.shrink()),
              ],
            ),
          ),
      ],
    );
  }
}

class _Legends extends StatelessWidget {
  const _Legends();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 20,
      runSpacing: 10,
      children: [
        _Legend(color: context.colors.primary, label: 'Daily goal met'),
        _Legend(color: context.colors.highlight, label: 'Some done'),
        const _Legend(color: Colors.transparent, label: 'Today', outlined: true),
      ],
    );
  }
}

class _PerfectDays extends StatelessWidget {
  const _PerfectDays({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CountUp(
          value: count.toDouble(),
          builder: (context, v) => Text(
            '${v.round()}',
            style: TextStyle(
              fontSize: context.fit(36, 26),
              fontWeight: FontWeight.w500,
              color: context.colors.primary,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            count == 1 ? 'day with all habits complete' : 'days with all habits complete',
            style: TextStyle(fontSize: context.fit(14, 13), color: context.colors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// A day of the grid popping up; the days follow each other diagonally.
class _PopIn extends StatelessWidget {
  const _PopIn({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delay = 35 * order;
    final total = delay + 380;
    return CountUp(
      value: 1,
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutBack),
      builder: (_, v) => Transform.scale(scale: v, child: child),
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
        // Shrinks to the row height when six weeks share a short screen.
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: complete
                ? context.colors.primary
                : partial
                ? context.colors.highlight
                : Colors.transparent,
            border: isToday ? Border.all(color: context.colors.primary, width: 1.6) : null,
          ),
          child: Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: complete || isToday ? FontWeight.w500 : FontWeight.w400,
              color: complete ? context.colors.onPrimary : context.colors.textPrimary,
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
            border: outlined ? Border.all(color: context.colors.primary, width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
