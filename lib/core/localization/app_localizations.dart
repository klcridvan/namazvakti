import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  // Dil kodunu kolayca alma
  String get languageCode => locale.languageCode;

  // Çevirilerin tutulduğu sözlük
  static final Map<String, Map<String, String>> _localizedValues = {
    'tr': {
      'app_title': 'Premium Pomodoro',
      'onboarding_simulation': 'Kişisel Analiz Yapılıyor...',
      'onboarding_simulation_subtitle': 'Sizin için en mükemmel çalışma düzeni optimize ediliyor.',
      'onboarding_q1': 'Neden ders çalışıyorsun?',
      'onboarding_q1_placeholder': 'Örn: Aileme güzel bir hayat sunmak için',
      'onboarding_q2': 'Hangi mesleği hedefliyorsun?',
      'onboarding_q2_placeholder': 'Örn: Doktor, Yazılım Mühendisi',
      'onboarding_complete': 'Analiz Tamamlandı!',
      'onboarding_start_button': 'Kişisel Çalışmaya Başla',
      
      'timer_focus': 'Odaklanma Süresi',
      'timer_short_break': 'Kısa Ara',
      'timer_long_break': 'Uzun Ara',
      'timer_start': 'Başlat',
      'timer_pause': 'Durdur',
      'timer_reset': 'Sıfırla',
      'timer_completed_dialog': 'Tebrikler! Bir seansı başarıyla tamamladın.',
      
      'stats_title': 'Gelişim & Ruh Hali',
      'stats_total_sessions': 'Toplam Pomodoro',
      'stats_total_minutes': 'Toplam Dakika',
      'stats_daily_mood': 'Günlük Ruh Hali Takipçisi',
      'stats_mood_question': 'Bugünkü çalışma verimliliğin nasıldı?',
      'mood_efficient': 'Çok Verimli',
      'mood_normal': 'Orta Seviye',
      'mood_tired': 'Yorgun / Düşük',
      'mood_unproductive': 'Verimsiz',
      
      'premium_upgrade': 'Premium\'a Yükselt',
      'premium_ad_free': '🚀 Reklamsız Deneyim',
      'premium_themes': '🎨 Özel Minimalist Temalar',
      'premium_toxic_quotes': '🔥 Genişletilmiş Toxic/Motivasyonel Sözler',
      'premium_buy_button': 'Premium\'u Keşfet - 9.99 TL / Ay',
      'premium_active': 'Premium Üyelik Aktif!',
      
      'settings_reminders': 'Akıllı Hatırlatıcılar',
      'settings_reminder_hint': 'Günde 2 kez derse çağırma saatlerini belirle.',
      'settings_language': 'Dil Seçimi',
      
      'notification_timer_title': 'Süre Doldu!',
      'notification_timer_body': 'Harika bir seans tamamlandı. Şimdi ara verme zamanı!',
      
      // Dinamik parametreli bildirim kalıpları
      'dynamic_notification_reminder': 'Hey! {profession} olmak için bugün çalışmaya başladın mı? Seni bekliyoruz!',
      'dynamic_notification_encouragement': 'Unutma: "{reason}" demiştin. {profession} olma yolunda bir pomodoro daha yapabilirsin!'
    },
    'en': {
      'app_title': 'Premium Pomodoro',
      'onboarding_simulation': 'Analyzing Your Profile...',
      'onboarding_simulation_subtitle': 'Optimizing the most perfect study routine for you.',
      'onboarding_q1': 'Why are you studying?',
      'onboarding_q1_placeholder': 'E.g., To provide a good life for my family',
      'onboarding_q2': 'What is your target profession?',
      'onboarding_q2_placeholder': 'E.g., Doctor, Software Engineer',
      'onboarding_complete': 'Analysis Completed!',
      'onboarding_start_button': 'Start Personalized Journey',
      
      'timer_focus': 'Focus Session',
      'timer_short_break': 'Short Break',
      'timer_long_break': 'Long Break',
      'timer_start': 'Start',
      'timer_pause': 'Pause',
      'timer_reset': 'Reset',
      'timer_completed_dialog': 'Congratulations! You successfully finished a session.',
      
      'stats_title': 'Progress & Mood',
      'stats_total_sessions': 'Total Pomodoros',
      'stats_total_minutes': 'Total Minutes',
      'stats_daily_mood': 'Daily Mood Tracker',
      'stats_mood_question': 'How was your study productivity today?',
      'mood_efficient': 'Highly Productive',
      'mood_normal': 'Moderate',
      'mood_tired': 'Tired / Low',
      'mood_unproductive': 'Unproductive',
      
      'premium_upgrade': 'Upgrade to Premium',
      'premium_ad_free': '🚀 Ad-Free Experience',
      'premium_themes': '🎨 Custom Minimalist Themes',
      'premium_toxic_quotes': '🔥 Extended Toxic/Motivational Quotes',
      'premium_buy_button': 'Explore Premium - \$9.99 / Month',
      'premium_active': 'Premium Membership Active!',
      
      'settings_reminders': 'Smart Reminders',
      'settings_reminder_hint': 'Define 2 daily study call times.',
      'settings_language': 'Language Settings',
      
      'notification_timer_title': 'Time is Up!',
      'notification_timer_body': 'A great session completed. Time to take a break!',
      
      'dynamic_notification_reminder': 'Hey! Did you start studying today to become a {profession}? We are waiting!',
      'dynamic_notification_encouragement': 'Remember: You said "{reason}". You can do one more Pomodoro on your way to becoming a {profession}!'
    }
  };

  // Çeviri fonksiyonu
  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }

  // Dinamik parametreli çeviri fonksiyonu (Örn: {profession} -> "Doktor")
  String translateWithParams(String key, Map<String, String> params) {
    String value = translate(key);
    params.forEach((paramKey, paramValue) {
      value = value.replaceAll('{$paramKey}', paramValue);
    });
    return value;
  }

  // Flutter'ın Lokalizasyon yapısına bağlanma
  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['tr', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
