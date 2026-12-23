import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/app_dates.dart';
import '../data/repositories/habit_repository.dart';

/// Bridge to the Apple Watch companion app (iOS only).
///
/// * Sends today's due habits to the watch whenever they change
///   (native side: ios/Runner/WatchBridge.swift -> WCSession application context).
/// * Receives "setDone" from the watch and toggles the habit for today.
///
/// On Android, or on iOS before the watch target is added, every call is a
/// no-op, so the phone app keeps working exactly as before.
class WatchService {
  WatchService(this._repo);

  final HabitRepository _repo;
  static const _channel = MethodChannel('hobit/watch');

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  void start() {
    if (!_supported) return;
    _channel.setMethodCallHandler(_onCall);
    _repo.addListener(_push);
    _push();
  }

  Future<void> _onCall(MethodCall call) async {
    if (call.method != 'setDone') return;
    final args = Map<String, dynamic>.from(call.arguments as Map);
    final id = args['id'] as String?;
    final done = args['done'] as bool?;
    if (id == null || done == null) return;
    final habit = _repo.habitById(id);
    if (habit == null) return;
    final today = AppDates.today();
    if (_repo.isCompleted(id, today) != done) {
      await _repo.toggleCompletion(habit, today);
    }
  }

  void _push() {
    final today = AppDates.today();
    final habits = _repo.habits.where((h) => h.isDueOn(today)).toList()
      ..sort((a, b) => b.priority != a.priority
          ? b.priority - a.priority
          : a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    final payload = <String, Object?>{
      'signedIn': _repo.uid != null,
      'date': AppDates.key(today),
      'habits': [
        for (final h in habits)
          {
            'id': h.id,
            'title': h.title,
            'done': _repo.isCompleted(h.id, today),
            'priority': h.priority,
          },
      ],
    };
    unawaited(
      _channel.invokeMethod<void>('updateHabits', payload).catchError((Object e) {
        // MissingPluginException until the watch bridge is installed: ignore.
        debugPrint('Watch update skipped: $e');
      }),
    );
  }
}
