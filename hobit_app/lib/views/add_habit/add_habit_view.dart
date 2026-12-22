import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_dates.dart';
import '../../core/habit_progress.dart';
import '../../core/screen_fit.dart';
import '../../data/repositories/buddy_repository.dart';
import '../../data/repositories/habit_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../models/habit.dart';
import '../../viewmodels/add_habit_viewmodel.dart';
import '../widgets/common.dart';
import 'friend_picker.dart';

/// Opens the two-step "New habit" flow (or edits [existing]).
Future<void> openAddHabit(BuildContext context, {Habit? existing}) async {
  final repo = context.read<HabitRepository>();
  final buddies = context.read<BuddyRepository>();
  final settings = context.read<SettingsRepository>();
  final uid = repo.uid;
  final defaultTime = uid == null ? '20:00' : await settings.defaultReminderTime(uid);
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => AddHabitViewModel(
          repo,
          buddies,
          existing: existing,
          defaultReminder: defaultTime,
        ),
        child: const AddHabitView(),
      ),
    ),
  );
}

class AddHabitView extends StatelessWidget {
  const AddHabitView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AddHabitViewModel>();
    return PopScope(
      canPop: vm.step == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) vm.back();
      },
      child: Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(begin: const Offset(0.05, 0), end: Offset.zero).animate(anim),
                child: child,
              ),
            ),
            child: vm.step == 1
                ? const _StepOne(key: ValueKey(1))
                : const _StepTwo(key: ValueKey(2)),
          ),
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Step $step of 2',
          style: TextStyle(fontSize: context.fit(12, 11), fontWeight: FontWeight.w600, color: AppColors.primary),
        ),
        SizedBox(height: context.fit(8, 4)),
        Row(
          children: [
            for (var i = 1; i <= 2; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.primary : AppColors.secondary,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              if (i == 1) const SizedBox(width: 6),
            ],
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Step 1 – habit name + start date
// ---------------------------------------------------------------------------

class _StepOne extends StatefulWidget {
  const _StepOne({super.key});

  @override
  State<_StepOne> createState() => _StepOneState();
}

class _StepOneState extends State<_StepOne> {
  late final TextEditingController _title;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: context.read<AddHabitViewModel>().title);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate(AddHabitViewModel vm) async {
    FocusScope.of(context).unfocus();
    final date = await showDatePicker(
      context: context,
      initialDate: vm.startDate,
      firstDate: vm.firstSelectableDate,
      lastDate: AppDates.addDays(AppDates.today(), 365),
    );
    if (date != null) vm.setStartDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AddHabitViewModel>();
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: context.fit(const EdgeInsets.fromLTRB(24, 8, 24, 16), const EdgeInsets.fromLTRB(20, 6, 20, 12)),
            children: [
              ScreenHeader(
                title: vm.isEditing ? 'Edit habit.' : 'Make it a habit.',
                subtitle: 'Start small. Make it yours.',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              SizedBox(height: context.fit(16, 10)),
              const _StepIndicator(step: 1),
              SizedBox(height: context.fit(24, 16)),
              const FieldLabel('Habit name'),
              TextField(
                controller: _title,
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onChanged: vm.setTitle,
                onSubmitted: (_) => vm.next(),
                decoration: InputDecoration(
                  hintText: 'e.g. Evening walk',
                  errorText: vm.titleError,
                  counterText: '',
                ),
              ),
              SizedBox(height: context.fit(16, 14)),
              const FieldLabel('Priority'),
              AppCard(
                padding: context.fit(const EdgeInsets.all(6), const EdgeInsets.all(4)),
                child: Row(
                  children: [
                    for (final p in [HabitPriority.low, HabitPriority.medium, HabitPriority.high])
                      Expanded(
                        child: _Segment(
                          label: HabitPriority.label(p),
                          selected: vm.priority == p,
                          onTap: () => vm.setPriority(p),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: context.fit(20, 14)),
              const FieldLabel('Times per day'),
              _GoalPicker(value: vm.target, onChanged: vm.setTarget),
              const SizedBox(height: 6),
              const Text(
                'More than once? For example, 10 glasses of water.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              SizedBox(height: context.fit(20, 14)),
              const FieldLabel('Start date'),
              if (context.isCompact)
                _DateRow(date: vm.startDate, onTap: () => _pickDate(vm))
              else ...[
                AppCard(
                  padding: const EdgeInsets.all(4),
                  child: CalendarDatePicker(
                    initialDate: vm.startDate,
                    firstDate: vm.firstSelectableDate,
                    lastDate: AppDates.addDays(AppDates.today(), 365),
                    onDateChanged: vm.setStartDate,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Starts ${AppDates.longDate(vm.startDate)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: context.fit(const EdgeInsets.fromLTRB(24, 0, 24, 16), const EdgeInsets.fromLTRB(20, 0, 20, 12)),
          child: PrimaryButton(
            label: 'Continue',
            trailing: Icons.arrow_forward,
            onPressed: () {
              FocusScope.of(context).unfocus();
              vm.next();
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Step 2 – frequency + reminder time
// ---------------------------------------------------------------------------

class _StepTwo extends StatelessWidget {
  const _StepTwo({super.key});

  Future<void> _pickTime(BuildContext context, AddHabitViewModel vm) async {
    final t = await showTimePicker(context: context, initialTime: vm.reminderTime);
    if (t != null) vm.setReminderTime(t);
  }

  Future<void> _save(BuildContext context, AddHabitViewModel vm) async {
    final ok = await vm.save();
    if (!ok || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(vm.savedMessage)),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AddHabitViewModel>();
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: context.fit(const EdgeInsets.fromLTRB(24, 8, 24, 16), const EdgeInsets.fromLTRB(20, 6, 20, 12)),
            children: [
              ScreenHeader(
                title: 'Find your rhythm.',
                subtitle: '“${vm.title.trim()}” · from ${AppDates.shortDate(vm.startDate)}',
                onBack: vm.back,
              ),
              SizedBox(height: context.fit(16, 10)),
              const _StepIndicator(step: 2),
              SizedBox(height: context.fit(24, 16)),
              const FieldLabel('Schedule'),
              AppCard(
                padding: context.fit(const EdgeInsets.all(6), const EdgeInsets.all(4)),
                child: Row(
                  children: [
                    for (final (type, label) in [
                      (ScheduleType.everyDay, 'Every day'),
                      (ScheduleType.weekdays, 'Weekdays'),
                      (ScheduleType.custom, 'Pick days'),
                    ])
                      Expanded(
                        child: _Segment(
                          label: label,
                          selected: vm.scheduleType == type,
                          onTap: () => vm.setScheduleType(type),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: context.fit(14, 10)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var wd = 1; wd <= 7; wd++)
                    _DayChip(
                      label: AppDates.weekdayMedium[wd - 1],
                      fullLabel: AppDates.weekdayLong[wd - 1],
                      selected: vm.days.contains(wd),
                      onTap: () => vm.toggleDay(wd),
                    ),
                ],
              ),
              SizedBox(height: context.fit(8, 6)),
              Text(
                vm.daysError ?? vm.daysPerWeekLabel,
                style: TextStyle(
                  fontSize: context.fit(12, 13),
                  fontWeight: FontWeight.w600,
                  color: vm.daysError != null
                      ? AppColors.error
                      : vm.days.isEmpty
                          ? AppColors.textSecondary
                          : AppColors.primary,
                ),
              ),
              SizedBox(height: context.fit(22, 14)),
              const FieldLabel('Reminder'),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: vm.reminderEnabled ? () => _pickTime(context, vm) : null,
                        borderRadius: BorderRadius.circular(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Remind me at',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  vm.reminderLabel,
                                  style: TextStyle(
                                    fontSize: context.fit(22, 18),
                                    fontWeight: FontWeight.w700,
                                    color: vm.reminderEnabled
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                if (vm.reminderEnabled)
                                  const Icon(Icons.edit_outlined, size: 16, color: AppColors.textSecondary),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Switch(
                      value: vm.reminderEnabled,
                      onChanged: vm.setReminderEnabled,
                    ),
                  ],
                ),
              ),
              if (vm.canInviteFriend) ...[
                SizedBox(height: context.fit(22, 14)),
                const FieldLabel('Do it with a friend (optional)'),
                const FriendPicker(),
                const SizedBox(height: 6),
                const Text(
                  'You both check in every day to grow a shared duo streak.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: context.fit(const EdgeInsets.fromLTRB(24, 0, 24, 8), const EdgeInsets.fromLTRB(20, 0, 20, 12)),
          child: PrimaryButton(
            label: vm.isEditing ? 'Save changes' : 'Save habit',
            loading: vm.isSaving,
            onPressed: () => _save(context, vm),
          ),
        ),
      ],
    );
  }
}

/// The chosen start date; tapping it opens the calendar.
class _DateRow extends StatelessWidget {
  const _DateRow({required this.date, required this.onTap});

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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppDates.isSameDay(date, AppDates.today()) ? 'Today' : AppDates.longDate(date),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.chevron_right, size: 20, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Daily goal: quick choices, a stepper, and tap-the-number to type any value.
class _GoalPicker extends StatelessWidget {
  const _GoalPicker({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  static const _quick = [1, 3, 5, 10];

  Future<void> _typeNumber(BuildContext context) async {
    final typed = await showDialog<int>(
      context: context,
      builder: (_) => _NumberDialog(initial: value),
    );
    if (typed != null) onChanged(typed);
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: context.fit(const EdgeInsets.fromLTRB(8, 6, 8, 12), const EdgeInsets.fromLTRB(8, 2, 8, 8)),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Less',
                onPressed: value > 1 ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _typeNumber(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      value == 1 ? 'Once a day' : '$value times a day',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'More',
                onPressed: value < HabitProgress.maxGoal ? () => onChanged(value + 1) : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final n in _quick)
                ChoiceChip(
                  label: Text('$n'),
                  selected: value == n,
                  onSelected: (_) => onChanged(n),
                ),
              ActionChip(
                label: const Text('Other'),
                onPressed: () => _typeNumber(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NumberDialog extends StatefulWidget {
  const _NumberDialog({required this.initial});

  final int initial;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.initial}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Times per day'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 2,
        decoration: InputDecoration(helperText: '1 to ${HabitProgress.maxGoal}'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(context, int.tryParse(_controller.text) ?? 1),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: context.fit(const EdgeInsets.symmetric(vertical: 12), const EdgeInsets.symmetric(vertical: 9)),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.fullLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String fullLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: fullLabel,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? AppColors.primary : AppColors.secondary,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
