import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/screen_fit.dart';
import '../viewmodels/progress_viewmodel.dart';
import 'widgets/common.dart';
import 'widgets/hobit_avatar.dart';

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
            padding: context.fit(const EdgeInsets.fromLTRB(24, 8, 24, 24), const EdgeInsets.fromLTRB(20, 6, 20, 16)),
            children: [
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
                            value: vm.dayLabel(vm.currentStreak),
                            label: 'Current streak',
                          ),
                          SizedBox(height: context.fit(14, 10)),
                          _StatCard(
                            value: vm.dayLabel(vm.bestStreak),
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
                        value: vm.dayLabel(vm.currentStreak),
                        label: 'Current streak',
                      ),
                    ),
                    SizedBox(width: context.fit(14, 10)),
                    Expanded(
                      child: _StatCard(
                        value: vm.dayLabel(vm.bestStreak),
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
            ],
          );
        },
      ),
    );
  }

  Widget _weekCard(BuildContext context, ProgressViewModel vm) {
    return AppCard(
        padding: context.fit(const EdgeInsets.fromLTRB(16, 16, 16, 14), const EdgeInsets.fromLTRB(14, 12, 14, 10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'This week',
                    style: TextStyle(fontSize: context.fit(17, 15), fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  vm.weekRange,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
            SizedBox(height: context.fit(10, 4)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: vm.weekPercent),
                  duration: const Duration(milliseconds: 600),
                  builder: (_, v, _) => Text(
                    '$v%',
                    style: TextStyle(
                      fontSize: context.fit(38, 28),
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                SizedBox(width: context.fit(14, 10)),
                Expanded(
                  child: Text(
                    vm.weekCaption,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
                          Text(d.title,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(
                            'with ${d.friend}${d.friendToday ? ' · checked in today' : ''}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      vm.dayLabel(d.streak),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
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
        color: AppColors.sage,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vm.encouragementTitle,
              style: TextStyle(
                fontSize: context.fit(15, 14),
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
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
      label: 'Habits completed each day this week: '
          '${bars.map((b) => '${b.label} ${b.done} of ${b.due}').join(', ')}',
      child: ExcludeSemantics(
        child: SizedBox(
          height: _height + 40,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final b in bars)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!b.isFuture && b.due > 0)
                        Text('${b.done}',
                            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          // "due" bar (light) behind "done" bar (dark)
                          Container(
                            width: 18,
                            height: b.due == 0 ? 3 : _height * b.due / max,
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: _height * b.done / max),
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeOutCubic,
                            builder: (_, h, _) => Container(
                              width: 18,
                              height: h,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(b.label,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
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
  const _StatCard({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: context.fit(const EdgeInsets.symmetric(horizontal: 16, vertical: 18), const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: context.fit(24, 19), fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
          SizedBox(height: context.fit(6, 2)),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
