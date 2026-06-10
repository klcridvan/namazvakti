import 'dart:convert';

class UserProfile {
  final String name;
  final String targetProfession;
  final String studyReason;
  final bool isOnboarded;
  final bool isPremium;
  final String reminderTime1;
  final String reminderTime2;
  final String selectedTheme;
  
  // NEW: Özelleştirilebilir Süreler (Dakika)
  final int focusDuration;
  final int shortBreakDuration;
  final int longBreakDuration;

  // Geri Dönme Sözü Parametreleri
  final int? promiseTime;
  final bool isPromiseActive;

  UserProfile({
    required this.name,
    required this.targetProfession,
    required this.studyReason,
    this.isOnboarded = false,
    this.isPremium = false,
    this.reminderTime1 = "09:00",
    this.reminderTime2 = "21:00",
    this.selectedTheme = "dark",
    this.focusDuration = 25,
    this.shortBreakDuration = 5,
    this.longBreakDuration = 15,
    this.promiseTime,
    this.isPromiseActive = false,
  });

  UserProfile copyWith({
    String? name,
    String? targetProfession,
    String? studyReason,
    bool? isOnboarded,
    bool? isPremium,
    String? reminderTime1,
    String? reminderTime2,
    String? selectedTheme,
    int? focusDuration,
    int? shortBreakDuration,
    int? longBreakDuration,
    int? promiseTime,
    bool? isPromiseActive,
  }) {
    return UserProfile(
      name: name ?? this.name,
      targetProfession: targetProfession ?? this.targetProfession,
      studyReason: studyReason ?? this.studyReason,
      isOnboarded: isOnboarded ?? this.isOnboarded,
      isPremium: isPremium ?? this.isPremium,
      reminderTime1: reminderTime1 ?? this.reminderTime1,
      reminderTime2: reminderTime2 ?? this.reminderTime2,
      selectedTheme: selectedTheme ?? this.selectedTheme,
      focusDuration: focusDuration ?? this.focusDuration,
      shortBreakDuration: shortBreakDuration ?? this.shortBreakDuration,
      longBreakDuration: longBreakDuration ?? this.longBreakDuration,
      promiseTime: promiseTime ?? this.promiseTime,
      isPromiseActive: isPromiseActive ?? this.isPromiseActive,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'targetProfession': targetProfession,
      'studyReason': studyReason,
      'isOnboarded': isOnboarded,
      'isPremium': isPremium,
      'reminderTime1': reminderTime1,
      'reminderTime2': reminderTime2,
      'selectedTheme': selectedTheme,
      'focusDuration': focusDuration,
      'shortBreakDuration': shortBreakDuration,
      'longBreakDuration': longBreakDuration,
      'promiseTime': promiseTime,
      'isPromiseActive': isPromiseActive,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      name: map['name'] ?? '',
      targetProfession: map['targetProfession'] ?? '',
      studyReason: map['studyReason'] ?? '',
      isOnboarded: map['isOnboarded'] ?? false,
      isPremium: map['isPremium'] ?? false,
      reminderTime1: map['reminderTime1'] ?? "09:00",
      reminderTime2: map['reminderTime2'] ?? "21:00",
      selectedTheme: map['selectedTheme'] ?? "dark",
      focusDuration: map['focusDuration'] ?? 25,
      shortBreakDuration: map['shortBreakDuration'] ?? 5,
      longBreakDuration: map['longBreakDuration'] ?? 15,
      promiseTime: map['promiseTime'],
      isPromiseActive: map['isPromiseActive'] ?? false,
    );
  }

  String toJson() => json.encode(toMap());

  factory UserProfile.fromJson(String source) => UserProfile.fromMap(json.decode(source));

  factory UserProfile.empty() {
    return UserProfile(
      name: '',
      targetProfession: '',
      studyReason: '',
      isOnboarded: false,
      isPremium: false,
    );
  }
}
