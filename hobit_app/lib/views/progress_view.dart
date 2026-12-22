import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../viewmodels/progress_viewmodel.dart';
import 'widgets/common.dart';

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
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              ScreenHeader(
                title: 'Look how far.',
                subtitle: 'Small actions add up to real progress.',
                onBack: onBack,
              ),
              const SizedBox(height: 20),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: _weekCard(vm)),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          _StatCard(
                            value: vm.dayLabel(vm.currentStreak),
                            label: 'Current streak',
                          ),
                          const SizedBox(height: 14),
                          _StatCard(
                            value: vm.dayLabel(vm.bestStreak),
                            label: 'Best streak',
                          ),
                          const SizedBox(height: 14),
                          _encouragementCard(vm),
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                _weekCard(vm),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        value: vm.dayLabel(vm.currentStreak),
                        label: 'Current streak',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _StatCard(
                        value: vm.dayLabel(vm.bestStreak),
                        label: 'Best streak',
                      ),
                    ),
                  ],
                ),
              ],
              ..._duoSection(vm),
              if (!wide) ...[
                const SizedBox(height: 14),
                _encouragementCard(vm),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _weekCard(ProgressViewModel vm) {
    return AppCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'This week',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  vm.weekRange,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: vm.weekPercent),
                  duration: const Duration(milliseconds: 600),
                  builder: (_, v, _) => Text(
                    '$v%',
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    vm.weekCaption,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _WeekChart(bars: vm.bars, max: vm.chartMax),
          ],
        ),
      );
  }

  /// The "Duo streaks" list (empty when there are none).
  List<Widget> _duoSection(ProgressViewModel vm) {
    return [
          if (vm.duos.isNotEmpty) ...[
            const SizedBox(height: 22),
            const SectionLabel('Duo streaks'),
            for (final d in vm.duos) ...[
              AppCard(
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.secondary,
                      child: Icon(Icons.group_outlined, size: 18, color: AppColors.primary),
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

  Widget _encouragementCard(ProgressViewModel vm) {
    return AppCard(
        color: AppColors.sage,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vm.encouragementTitle,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(vm.encouragementBody, style: const TextStyle(fontSize: 13)),
          ],
        ),
      );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.bars, required this.max});

  final List<DayBar> bars;
  final int max;

  static const _height = 130.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Habits completed each day this week: '
          '${bars.map((b) => '${b.label} ${b.done} of ${b.due}').join(', ')}',
      child: ExcludeSemantics(
        child: SizedBox(
          height: _height + 24,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
