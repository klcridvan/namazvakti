import 'dart:convert';

class MoodLog {
  final String id;
  final DateTime date; // Genellikle günün başlangıcı (Yıl-Ay-Gün şeklinde sıfırlanmış)
  final String moodEmoji; // Örn: '🔥' (Çok Verimli), '🧠' (Orta), '😴' (Düşük), '😭' (Verimsiz)
  final int efficiencyScore; // 1 ile 4 arasında bir değer
  final String note; // İsteğe bağlı günlük kısa not

  MoodLog({
    required this.id,
    required this.date,
    required this.moodEmoji,
    required this.efficiencyScore,
    this.note = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'moodEmoji': moodEmoji,
      'efficiencyScore': efficiencyScore,
      'note': note,
    };
  }

  factory MoodLog.fromMap(Map<String, dynamic> map) {
    return MoodLog(
      id: map['id'] ?? '',
      date: DateTime.parse(map['date']),
      moodEmoji: map['moodEmoji'] ?? '🧠',
      efficiencyScore: map['efficiencyScore'] ?? 2,
      note: map['note'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory MoodLog.fromJson(String source) => MoodLog.fromMap(json.decode(source));
}
