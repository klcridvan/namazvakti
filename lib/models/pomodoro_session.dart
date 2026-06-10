import 'dart:convert';

class PomodoroSession {
  final String id;
  final DateTime date;
  final int durationMinutes;
  final bool isCompleted;
  final String type; // 'focus', 'shortBreak', 'longBreak'

  PomodoroSession({
    required this.id,
    required this.date,
    required this.durationMinutes,
    required this.isCompleted,
    required this.type,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'durationMinutes': durationMinutes,
      'isCompleted': isCompleted,
      'type': type,
    };
  }

  factory PomodoroSession.fromMap(Map<String, dynamic> map) {
    return PomodoroSession(
      id: map['id'] ?? '',
      date: DateTime.parse(map['date']),
      durationMinutes: map['durationMinutes'] ?? 0,
      isCompleted: map['isCompleted'] ?? false,
      type: map['type'] ?? 'focus',
    );
  }

  String toJson() => json.encode(toMap());

  factory PomodoroSession.fromJson(String source) => PomodoroSession.fromMap(json.decode(source));
}
