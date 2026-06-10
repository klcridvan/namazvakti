import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/user_profile.dart';

import 'notification_service.dart';
import 'storage_service.dart';

enum TimerMode { focus, shortBreak, longBreak }
enum TimerStatus { idle, running, paused }

class TimerService extends ChangeNotifier {
  static final TimerService _instance = TimerService._internal();
  factory TimerService() => _instance;
  TimerService._internal();

  Timer? _timer;

  TimerMode _currentMode   = TimerMode.focus;
  TimerStatus _currentStatus = TimerStatus.idle;
  int _secondsRemaining       = 25 * 60;
  int _completedSessionsToday = 0;
  int _pomodoroCountForReward = 0;  // Counts toward rewarded ad trigger

  /// Called after each completed focus session.
  /// UI subscribes to this to trigger ads and update stats.
  void Function(int durationMinutes)? onSessionCompleted;

  TimerMode get currentMode => _currentMode;
  TimerStatus get currentStatus => _currentStatus;
  int get secondsRemaining => _secondsRemaining;
  int get completedSessionsToday => _completedSessionsToday;
  
  double progressPercentage(UserProfile profile) {
    int maxDuration = totalDurationForMode(_currentMode, profile);
    return (maxDuration - _secondsRemaining) / maxDuration;
  }

  String get formattedTime {
    int minutes = _secondsRemaining ~/ 60;
    int seconds = _secondsRemaining % 60;
    String minutesStr = minutes.toString().padLeft(2, '0');
    String secondsStr = seconds.toString().padLeft(2, '0');
    return "$minutesStr:$secondsStr";
  }

  // Süreler statik sabitlerden ziyade kullanıcı profiline göre dinamik hesaplanır
  int totalDurationForMode(TimerMode mode, UserProfile profile) {
    switch (mode) {
      case TimerMode.focus:
        return profile.focusDuration * 60;
      case TimerMode.shortBreak:
        return profile.shortBreakDuration * 60;
      case TimerMode.longBreak:
        return profile.longBreakDuration * 60;
    }
  }

  void startTimer(UserProfile profile, String languageCode) {
    if (_currentStatus == TimerStatus.running) return;

    _currentStatus = TimerStatus.running;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        _secondsRemaining--;
        notifyListeners();
      } else {
        _onTimerComplete(profile, languageCode);
      }
    });
  }

  void pauseTimer() {
    if (_currentStatus != TimerStatus.running) return;

    _timer?.cancel();
    _currentStatus = TimerStatus.paused;
    notifyListeners();
  }

  void resetTimer(UserProfile profile) {
    _timer?.cancel();
    _currentStatus = TimerStatus.idle;
    _secondsRemaining = totalDurationForMode(_currentMode, profile);
    notifyListeners();
  }

  void switchMode(TimerMode mode, UserProfile profile) {
    _timer?.cancel();
    _currentStatus = TimerStatus.idle;
    _currentMode = mode;
    _secondsRemaining = totalDurationForMode(mode, profile);
    notifyListeners();
  }

  void _onTimerComplete(UserProfile profile, String languageCode) async {
    _timer?.cancel();
    _currentStatus = TimerStatus.idle;

    final completedMode = _currentMode;

    await NotificationService().showTimerCompleteNotification(
      isBreak: completedMode != TimerMode.focus,
      profile: profile,
      languageCode: languageCode,
    );

    if (completedMode == TimerMode.focus) {
      _completedSessionsToday++;
      _pomodoroCountForReward++;

      // Persist session to disk
      await StorageService().recordSession(profile.focusDuration);

      // Notify the UI (for ad triggers and stat refresh)
      onSessionCompleted?.call(profile.focusDuration);

      if (_completedSessionsToday % 4 == 0) {
        _currentMode = TimerMode.longBreak;
      } else {
        _currentMode = TimerMode.shortBreak;
      }
    } else {
      _currentMode = TimerMode.focus;
    }

    _secondsRemaining = totalDurationForMode(_currentMode, profile);
    notifyListeners();
  }

  bool get shouldShowRewardedAd => _pomodoroCountForReward > 0 && _pomodoroCountForReward % 3 == 0;



  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
