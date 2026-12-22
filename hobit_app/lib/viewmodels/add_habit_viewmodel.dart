import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_dates.dart';
import '../core/friend_search.dart';
import '../core/habit_progress.dart';
import '../core/invite_message.dart';
import '../data/remote/buddy_service.dart';
import '../data/repositories/buddy_repository.dart';
import '../data/repositories/habit_repository.dart';
import '../models/friend.dart';
import '../models/habit.dart';

enum ScheduleType { everyDay, weekdays, custom, monthly, once }

/// Two-step habit creation (Design Justification 1.4):
///   Step 1 – habit name + start date
///   Step 2 – repetition frequency + reminder time
/// The same ViewModel is used to edit an existing habit.
class AddHabitViewModel extends ChangeNotifier {
  AddHabitViewModel(
    this._repo,
    this._buddies, {
    Habit? existing,
    String defaultReminder = '20:00',
  }) : _existing = existing {
    final e = existing;
    if (e != null) {
      _title = e.title;
      _startDate = e.startDate;
      _days = {...e.repeatDays};
      _reminderEnabled = e.reminderEnabled;
      _reminderTime = _parse(e.reminderTime ?? defaultReminder);
      switch (e.repeat) {
        case HabitRepeat.weekly:
          _scheduleType = _typeFor(_days);
        case HabitRepeat.monthly:
          _scheduleType = ScheduleType.monthly;
          _monthDay = e.monthDay;
        case HabitRepeat.once:
          _scheduleType = ScheduleType.once;
          _onceDate = e.startDate;
      }
      _priority = e.priority;
      _target = HabitProgress.goal(e.targetValue);
    } else {
      _reminderTime = _parse(defaultReminder);
    }
  }

  final HabitRepository _repo;
  final BuddyRepository _buddies;
  final Habit? _existing;

  int _step = 1;
  String _title = '';
  DateTime _startDate = AppDates.today();
  // New habits start with no day selected: tapping a day adds it.
  ScheduleType _scheduleType = ScheduleType.custom;
  Set<int> _days = {};
  int? _monthDay;
  DateTime? _onceDate;
  bool _reminderEnabled = true;
  late TimeOfDay _reminderTime;
  bool _saving = false;
  String? _titleError;
  String? _daysError;
  int _priority = HabitPriority.medium;
  int _target = 1;
  String _friendQuery = '';
  Friend? _friend;
  List<Friend> _friendResults = const [];
  bool _searchingFriend = false;
  String? _friendNotFound;
  String? _friendMessage;
  Timer? _searchTimer;
  int _searchId = 0;
  bool _disposed = false;

  bool get isEditing => _existing != null;
  int get step => _step;
  String get title => _title;
  DateTime get startDate => _startDate;
  ScheduleType get scheduleType => _scheduleType;
  Set<int> get days => _days;

  HabitRepeat get repeat => switch (_scheduleType) {
        ScheduleType.monthly => HabitRepeat.monthly,
        ScheduleType.once => HabitRepeat.once,
        _ => HabitRepeat.weekly,
      };

  /// Monthly habits: suggests the day of the start date until one is picked.
  int get monthDay => _monthDay ?? _startDate.day;

  /// One-time habits: suggests the start date until a date is picked.
  DateTime get onceDate {
    final today = AppDates.today();
    return _onceDate ?? (_startDate.isBefore(today) ? today : _startDate);
  }

  /// A duo streak counts weekly days, so a shared habit stays weekly.
  bool get canUseDates => _existing?.buddyId == null;
  bool get reminderEnabled => _reminderEnabled;
  TimeOfDay get reminderTime => _reminderTime;
  bool get isSaving => _saving;
  String? get titleError => _titleError;
  String? get daysError => _daysError;
  int get priority => _priority;

  /// Daily goal: 1 = simple check box, more = counter (10 glasses, 35 prayers).
  int get target => _target;

  /// Friend search: the chosen friend, or the matches for the typed text.
  Friend? get friend => _friend;
  List<Friend> get friendResults => _friendResults;
  bool get isSearchingFriend => _searchingFriend;

  /// The text nobody was found for (shows the "invite them" card).
  String? get friendNotFound => _friendNotFound;

  /// Calm hint under the field, e.g. when offline.
  String? get friendMessage => _friendMessage;

  String get inviteText =>
      InviteMessage.text(myName: _buddies.myName, myNickname: _buddies.nickname);

  /// A duo streak can only be started when creating a habit.
  bool get canInviteFriend => _existing == null && repeat == HabitRepeat.weekly;

  /// Earliest selectable start date.
  DateTime get firstSelectableDate {
    final today = AppDates.today();
    final e = _existing;
    if (e != null && e.startDate.isBefore(today)) return e.startDate;
    return today;
  }

  String get reminderLabel =>
      AppDates.formatTime(AppDates.timeKey(_reminderTime.hour, _reminderTime.minute));

  String get daysPerWeekLabel => switch (_days.length) {
        0 => 'Tap one day for a weekly habit, or several.',
        1 => 'Every ${AppDates.weekdayLong[_days.first - 1]}',
        final n => '$n days a week',
      };

  /// Shown after saving. A habit that is not due today is missing from the
  /// Today list, so this says when it will appear.
  String get savedMessage {
    if (isEditing) return 'Habit updated';
    final today = AppDates.today();
    final first = _withSchedule(_newHabit('')).nextDueDate(today) ?? today;
    if (repeat == HabitRepeat.once) return 'Saved for ${AppDates.longDate(first)}.';
    if (AppDates.isSameDay(first, today)) return 'Habit saved. You got this!';
    return 'Habit saved. It starts on ${AppDates.longDate(first)}.';
  }

  // ---------- Step 1 ----------

  void setTitle(String value) {
    _title = value;
    if (_titleError != null) {
      _titleError = null;
      notifyListeners();
    }
  }

  void setPriority(int p) {
    _priority = p;
    notifyListeners();
  }

  void setTarget(int value) {
    _target = HabitProgress.goal(value);
    notifyListeners();
  }

  void setStartDate(DateTime d) {
    _startDate = AppDates.dateOnly(d);
    _onceDate = null;
    notifyListeners();
  }

  void setMonthDay(int day) {
    _monthDay = day;
    notifyListeners();
  }

  void setOnceDate(DateTime d) {
    _onceDate = AppDates.dateOnly(d);
    notifyListeners();
  }

  /// Returns true if Step 1 is valid and moves to Step 2.
  bool next() {
    final t = _title.trim();
    if (t.isEmpty) {
      _titleError = 'Give your habit a name';
    } else if (t.length > 40) {
      _titleError = 'Keep it short (max 40 characters)';
    } else {
      _titleError = null;
    }
    if (_titleError != null) {
      notifyListeners();
      return false;
    }
    _step = 2;
    notifyListeners();
    return true;
  }

  void back() {
    _step = 1;
    notifyListeners();
  }

  // ---------- Step 2 ----------

  /// "Every day" and "Weekdays" fill the days in; switching from them to
  /// "Pick days" clears the row so the user picks days one by one.
  void setScheduleType(ScheduleType type) {
    if (type == _scheduleType) return;
    _scheduleType = type;
    switch (type) {
      case ScheduleType.everyDay:
        _days = {1, 2, 3, 4, 5, 6, 7};
      case ScheduleType.weekdays:
        _days = {1, 2, 3, 4, 5};
      case ScheduleType.custom || ScheduleType.monthly || ScheduleType.once:
        _days = {};
    }
    _daysError = null;
    notifyListeners();
  }

  void toggleDay(int weekday) {
    final next = {..._days};
    if (!next.remove(weekday)) next.add(weekday);
    _days = next;
    _scheduleType = _typeFor(next);
    _daysError = null;
    notifyListeners();
  }

  /// Searches shortly after the user stops typing.
  void setFriendQuery(String v) {
    _friendQuery = v.trim();
    _searchTimer?.cancel();
    _searchId++; // answers for older text are ignored
    _friendResults = const [];
    _friendNotFound = null;
    _friendMessage = null;
    _searchingFriend =
        FriendSearch.cleanNickname(_friendQuery).length >= FriendSearch.minQuery;
    if (_searchingFriend) {
      _searchTimer = Timer(const Duration(milliseconds: 450), searchFriend);
    }
    notifyListeners();
  }

  Future<void> searchFriend() async {
    _searchTimer?.cancel();
    final id = ++_searchId;
    final query = _friendQuery;
    if (FriendSearch.cleanNickname(query).length < FriendSearch.minQuery) return;
    _searchingFriend = true;
    notifyListeners();
    var found = const <Friend>[];
    String? message;
    try {
      found = await _buddies.searchFriends(query);
    } on BuddyException catch (e) {
      message = e.message;
    }
    if (_disposed || id != _searchId) return;
    _searchingFriend = false;
    _friendResults = found;
    _friendMessage = message;
    _friendNotFound = message == null && found.isEmpty ? query : null;
    notifyListeners();
  }

  void pickFriend(Friend? f) {
    _searchTimer?.cancel();
    _searchId++;
    _friend = f;
    _friendQuery = '';
    _friendResults = const [];
    _friendNotFound = null;
    _friendMessage = null;
    _searchingFriend = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchTimer?.cancel();
    super.dispose();
  }

  void setReminderEnabled(bool v) {
    _reminderEnabled = v;
    notifyListeners();
  }

  void setReminderTime(TimeOfDay t) {
    _reminderTime = t;
    notifyListeners();
  }

  Future<bool> save() async {
    if (repeat == HabitRepeat.weekly && _days.isEmpty) {
      _daysError = 'Choose at least one day';
      notifyListeners();
      return false;
    }
    // Text without a chosen friend: don't silently save a solo habit.
    if (canInviteFriend && _friend == null && _friendQuery.isNotEmpty) {
      _friendMessage = 'Pick your friend from the list, or clear this field.';
      notifyListeners();
      return false;
    }
    _saving = true;
    notifyListeners();
    try {
      final reminder = AppDates.timeKey(_reminderTime.hour, _reminderTime.minute);
      final e = _existing;

      // Optional duo streak: send the invite first,
      // so we never save a habit that points to a missing invitation.
      String? buddyId;
      final friend = _friend;
      if (canInviteFriend && friend != null) {
        try {
          buddyId = await _buddies.invite(
            friend: friend,
            habitTitle: _title.trim(),
            repeatDays: _sortedDays,
            targetValue: _target,
          );
        } on BuddyException catch (err) {
          _friendMessage = err.message;
          return false;
        }
      }

      final base = e ?? _newHabit(_repo.newHabitId()).copyWith(buddyId: buddyId);
      final habit = _withSchedule(base).copyWith(
        title: _title.trim(),
        reminderTime: reminder,
        reminderEnabled: _reminderEnabled,
        priority: _priority,
        targetValue: _target,
      );
      await _repo.saveHabit(habit);
      return true;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  List<int> get _sortedDays => _days.toList()..sort();

  Habit _newHabit(String id) => Habit(
        id: id,
        ownerId: _repo.uid ?? '',
        title: _title.trim(),
        repeatDays: const [],
        startDate: _startDate,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

  Habit _withSchedule(Habit h) => h.copyWith(
        repeat: repeat,
        repeatDays: _sortedDays,
        monthDay: monthDay,
        startDate: repeat == HabitRepeat.once ? onceDate : _startDate,
      );

  static ScheduleType _typeFor(Set<int> days) {
    if (days.length == 7) return ScheduleType.everyDay;
    if (days.length == 5 && days.every((d) => d <= 5)) return ScheduleType.weekdays;
    return ScheduleType.custom;
  }

  static TimeOfDay _parse(String hhmm) {
    final p = hhmm.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }
}
