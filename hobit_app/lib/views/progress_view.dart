import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/screen_fit.dart';
import '../viewmodels/progress_viewmodel.dart';
import 'widgets/common.dart';
import 'widgets/hobit_avatar.dart';
import 'widgets/motion.dart';

class ProgressView extends StatelessWidget {
  const ProgressView({super.key, required this.onBack});

  final VoidCallback onBack;

  /// Content width from which Progress uses two columns
  /// (phone in landscape, tablets).
  static const _wideBreakpoint = 640.0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProgressViewModel>();

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= _wideBreakpoint;
          return ListView(
            padding: context.fit(
              const EdgeInsets.fromLTRB(24, 8, 24, 24),
              const EdgeInsets.fromLTRB(20, 6, 20, 16),
            ),
            children: staggered([
              ScreenHeader(
                title: 'Look how far.',
                subtitle: 'Small actions add up to real progress.',
                onBack: onBack,
              ),
              SizedBox(height: context.fit(20, 10)),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: _weekCard(context, vm)),
                    SizedBox(width: context.fit(14, 10)),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          _StatCard(
                            days: vm.currentStreak,
                            dayLabel: vm.dayLabel,
                            icon: Icons.local_fire_department_rounded,
                            colors: context.colors.peach,
                            label: 'Current streak',
                          ),
                          SizedBox(height: context.fit(14, 10)),
                          _StatCard(
                            days: vm.bestStreak,
                            dayLabel: vm.dayLabel,
                            icon: Icons.emoji_events_rounded,
                            colors: context.colors.lilac,
                            label: 'Best streak',
                          ),
                          SizedBox(height: context.fit(14, 10)),
                          _encouragementCard(context, vm),
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                _weekCard(context, vm),
                SizedBox(height: context.fit(14, 10)),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        days: vm.currentStreak,
                        dayLabel: vm.dayLabel,
                        icon: Icons.local_fire_department_rounded,
                        colors: context.colors.peach,
                        label: 'Current streak',
                      ),
                    ),
                    SizedBox(width: context.fit(14, 10)),
                    Expanded(
                      child: _StatCard(
                        days: vm.bestStreak,
                        dayLabel: vm.dayLabel,
                        icon: Icons.emoji_events_rounded,
                        colors: context.colors.lilac,
                        label: 'Best streak',
                      ),
                    ),
                  ],
                ),
              ],
              ..._duoSection(context, vm),
              if (!wide) ...[
                SizedBox(height: context.fit(14, 10)),
                _encouragementCard(context, vm),
              ],
            ]),
          );
        },
      ),
    );
  }

  Widget _weekCard(BuildContext context, ProgressViewModel vm) {
    return AppCard(
      padding: context.fit(
        const EdgeInsets.fromLTRB(16, 16, 16, 14),
        const EdgeInsets.fromLTRB(14, 12, 14, 10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'This week',
                  style: TextStyle(fontSize: context.fit(17, 15), fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                vm.weekRange,
                style: TextStyle(fontSize: 11, color: context.colors.textSecondary),
              ),
            ],
          ),
          SizedBox(height: context.fit(10, 4)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CountUp(
                value: vm.weekPercent.toDouble(),
                builder: (context, v) => Text(
                  '${v.round()}%',
                  style: TextStyle(
                    fontSize: context.fit(38, 28),
                    fontWeight: FontWeight.w500,
                    color: context.colors.primary,
                  ),
                ),
              ),
              SizedBox(width: context.fit(14, 10)),
              Expanded(
                child: Text(
                  vm.weekCaption,
                  style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
                ),
              ),
            ],
          ),
          SizedBox(height: context.fit(16, 8)),
          _WeekChart(bars: vm.bars, max: vm.chartMax),
        ],
      ),
    );
  }

  /// The "Duo streaks" list (empty when there are none).
  List<Widget> _duoSection(BuildContext context, ProgressViewModel vm) {
    return [
      if (vm.duos.isNotEmpty) ...[
        SizedBox(height: context.fit(22, 14)),
        const SectionLabel('Duo streaks'),
        for (final d in vm.duos) ...[
          AppCard(
            child: Row(
              children: [
                HobitAvatar(
                  avatar: d.avatar,
                  name: d.friend,
                  size: 38,
                  live: true,
                  cheers: d.friendToday ? 1 : 0,
                  cheerOnTap: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.title,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'with ${d.friend}${d.friendToday ? ' · checked in today' : ''}',
                        style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Text(
                  vm.dayLabel(d.streak),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: context.colors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    ];
  }

  Widget _encouragementCard(BuildContext context, ProgressViewModel vm) {
    return AppCard(
      color: context.colors.sage,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            vm.encouragementTitle,
            style: TextStyle(
              fontSize: context.fit(15, 14),
              fontWeight: FontWeight.w500,
              color: context.colors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(vm.encouragementBody, style: TextStyle(fontSize: context.fit(13, 12))),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.bars, required this.max});

  final List<DayBar> bars;
  final int max;

  static const _height = 120.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Habits completed each day this week: '
          '${bars.map((b) => '${b.label} ${b.done} of ${b.due}').join(', ')}',
      child: ExcludeSemantics(
        child: SizedBox(
          // Room for the labels and for the little overshoot of the bars.
          height: _height + 54,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, b) in bars.indexed)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!b.isFuture && b.due > 0)
                        Text(
                          '${b.done}',
                          style: TextStyle(fontSize: 10, color: context.colors.textSecondary),
                        ),
                      const SizedBox(height: 4),
                      Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          // "due" bar (light) behind "done" bar (dark)
                          Container(
                            width: 28,
                            height: b.due == 0 ? 3 : _height * b.due / max,
                            decoration: BoxDecoration(
                              color: context.colors.secondary,
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                          // Each bar starts to grow a little after the last.
                          CountUp(
                            value: b.done / max,
                            duration: Duration(milliseconds: 700 + 110 * i),
                            curve: Interval(
                              110 * i / (700 + 110 * i),
                              1,
                              curve: Curves.easeOutBack,
                            ),
                            builder: (_, v) => Container(
                              width: 28,
                              height: math.max(0, _height * v),
                              decoration: BoxDecoration(
                                color: context.colors.bars[i % context.colors.bars.length],
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        b.label,
                        style: TextStyle(fontSize: 11, color: context.colors.textSecondary),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.days,
    required this.dayLabel,
    required this.label,
    required this.icon,
    required this.colors,
  });

  final int days;
  final String Function(int days) dayLabel;
  final String label;
  final IconData icon;
  final ColorPair colors;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: colors.fill,
      padding: context.fit(
        const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      child: Row(
        children: [
          Container(
            width: context.fit(38, 32),
            height: context.fit(38, 32),
            decoration: BoxDecoration(shape: BoxShape.circle, color: context.colors.card),
            child: CountUp(
              value: 1,
              duration: const Duration(milliseconds: 1000),
              curve: Curves.elasticOut,
              builder: (_, v) => Transform.scale(
                scale: v,
                child: Icon(icon, size: context.fit(22, 18), color: colors.ink),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CountUp(
                    value: days.toDouble(),
                    builder: (context, v) => Text(
                      dayLabel(v.round()),
                      style: TextStyle(
                        fontSize: context.fit(22, 18),
                        fontWeight: FontWeight.w500,
                        color: context.colors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(fontSize: 12, color: context.colors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
