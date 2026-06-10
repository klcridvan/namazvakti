import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/localization/app_localizations.dart';
import 'core/services/notification_service.dart';
import 'core/services/timer_service.dart';
import 'core/services/quotes_service.dart';
import 'models/user_profile.dart';
import 'core/services/storage_service.dart';
import 'core/services/ad_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().initialize();
  await AdService().initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale _locale = const Locale('tr');
  UserProfile _userProfile = UserProfile.empty();

  // Simüle edilmiş veri tabanı (Aylık Ruh Hali Günlüğü)
  final Map<String, String> _moodLogsDatabase = {
    "2026-06-02": "🔥",
    "2026-06-01": "🧠",
    "2026-05-31": "😴",
    "2026-05-30": "😭",
  };

  int _totalSessions = 0;
  int _totalMinutes = 0;
  int _rewardStarsEarned = 0;
  Map<String, int> _dailyLogsDatabase = {};

  @override
  void initState() {
    super.initState();
    _loadData();
    
    // Wire TimerService completion callback
    TimerService().onSessionCompleted = (durationMinutes) async {
      // Refresh stats from storage
      final sessions = await StorageService().getTotalSessions();
      final minutes = await StorageService().getTotalMinutes();
      final dailyLogs = await StorageService().getDailyLogs();
      if (mounted) {
        setState(() {
          _totalSessions = sessions;
          _totalMinutes = minutes;
          _dailyLogsDatabase = dailyLogs;
        });
      }

      // Ad Trigger Logic
      if (!_userProfile.isPremium) {
        if (TimerService().shouldShowRewardedAd) {
          AdService().showRewardedAd(
            onRewardEarned: (ad, reward) async {
              await StorageService().incrementRewardStars();
              final stars = await StorageService().getRewardStars();
              if (mounted) {
                setState(() {
                  _rewardStarsEarned = stars;
                });
              }
            },
          );
        } else {
          AdService().showInterstitialAd();
        }
      }
    };
  }

  Future<void> _loadData() async {
    final profile = await StorageService().loadProfile();
    final moodLogs = await StorageService().getMoodLogs();
    final sessions = await StorageService().getTotalSessions();
    final minutes = await StorageService().getTotalMinutes();
    final stars = await StorageService().getRewardStars();
    final dailyLogs = await StorageService().getDailyLogs();

    if (mounted) {
      setState(() {
        if (profile != null) {
          _userProfile = profile;
        }
        if (moodLogs.isNotEmpty) {
          _moodLogsDatabase.clear();
          _moodLogsDatabase.addAll(moodLogs);
        }
        _totalSessions = sessions;
        _totalMinutes = minutes;
        _rewardStarsEarned = stars;
        _dailyLogsDatabase = dailyLogs;
      });
    }
  }

  void changeLanguage(String langCode) {
    setState(() {
      _locale = Locale(langCode);
    });
  }

  void updateProfile(UserProfile newProfile) async {
    setState(() {
      _userProfile = newProfile;
    });
    await StorageService().saveProfile(_userProfile);
    NotificationService().scheduleDailyReminders(
      profile: _userProfile,
      languageCode: _locale.languageCode,
    );
  }

  void updateMood(String dateKey, String emoji) async {
    setState(() {
      _moodLogsDatabase[dateKey] = emoji;
    });
    await StorageService().saveMoodLog(dateKey, emoji);
  }

  @override
  Widget build(BuildContext context) {
    final bool isPremium = _userProfile.isPremium;
    final ThemeData activeTheme = _buildAppTheme(isPremium, _userProfile.selectedTheme);

    return MaterialApp(
      title: 'Premium Pomodoro',
      debugShowCheckedModeBanner: false,
      theme: activeTheme,
      locale: _locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr', ''),
        Locale('en', ''),
      ],
      home: Stack(
        children: [
          _userProfile.isOnboarded
              ? HomeScreen(
                  profile: _userProfile,
                  moodLogs: _moodLogsDatabase,
                  dailyLogs: _dailyLogsDatabase,
                  languageCode: _locale.languageCode,
                  onProfileUpdated: updateProfile,
                  onLanguageChanged: changeLanguage,
                  onMoodUpdated: updateMood,
                  totalSessions: _totalSessions,
                  totalMinutes: _totalMinutes,
                  rewardStars: _rewardStarsEarned,
                )
              : OnboardingScreen(
                  onComplete: (profile) {
                    updateProfile(profile.copyWith(isOnboarded: true));
                  },
                ),
                
          if (_userProfile.isPromiseActive && _userProfile.promiseTime != null)
            PromiseLockscreen(
              profile: _userProfile,
              languageCode: _locale.languageCode,
              onReleasePromise: () {
                updateProfile(
                  _userProfile.copyWith(
                    isPromiseActive: false,
                    promiseTime: null,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  ThemeData _buildAppTheme(bool isPremium, String themeName) {
    if (isPremium && themeName == 'premium_gold') {
      return ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F0E0C),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD4AF37),
          secondary: Color(0xFFAA7C11),
          surface: Color(0xFF1F1D17),
        ),
      );
    } else if (isPremium && themeName == 'toxic_red') {
      return ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D0202),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF3B30),
          secondary: Color(0xFF8B0000),
          surface: Color(0xFF1C0A0A),
        ),
      );
    }
    
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF0A0E17),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF007AFF),
        secondary: Color(0xFF5856D6),
        surface: Color(0xFF121A2E),
      ),
    );
  }
}

// --- ONBOARDING & ANALİZ SİMÜLASYONU EKRANI ---
class OnboardingScreen extends StatefulWidget {
  final Function(UserProfile) onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _professionController = TextEditingController();
  final _reasonController = TextEditingController();
  
  bool _isAnalyzing = false;
  double _analysisProgress = 0.0;
  String _simulationText = "";

  void _startAnalysis() {
    if (_nameController.text.isEmpty ||
        _professionController.text.isEmpty ||
        _reasonController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen tüm alanları doldurun.")),
      );
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _simulationText = "Bilişsel profillendirme yapılıyor...";
    });

    Timer.periodic(const Duration(milliseconds: 300), (timer) {
      if (mounted) {
        setState(() {
          _analysisProgress += 0.25;
          if (_analysisProgress == 0.25) {
            _simulationText = "Çalışma saatleri optimize ediliyor...";
          } else if (_analysisProgress == 0.50) {
            _simulationText = "Kişiselleştirilmiş motivasyon kütüphanesi oluşturuluyor...";
          } else if (_analysisProgress == 0.75) {
            _simulationText = "${_nameController.text} için odaklanma haritası çıkarılıyor...";
          } else if (_analysisProgress >= 1.0) {
            timer.cancel();
            widget.onComplete(
              UserProfile(
                name: _nameController.text,
                targetProfession: _professionController.text,
                studyReason: _reasonController.text,
              ),
            );
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: _isAnalyzing ? _buildSimulationUI() : _buildSurveyUI(),
        ),
      ),
    );
  }

  Widget _buildSurveyUI() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          const Text(
            "Kişisel Analiz & Profilleme",
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            "Sadece hedefini belirle, gerisini akıllı Pomodoro algoritmasına bırak.",
            style: TextStyle(color: Colors.grey, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: "Adın nedir?",
              hintText: "Örn: Ahmet, Zeynep",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _professionController,
            decoration: const InputDecoration(
              labelText: "Hangi mesleği hedefliyorsun?",
              hintText: "Örn: Doktor, Yazılımcı",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _reasonController,
            decoration: const InputDecoration(
              labelText: "Neden ders çalışıyorsun?",
              hintText: "Örn: Aileme güzel bir hayat sunmak için",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _startAnalysis,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("Kişisel Analiz Yap", style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildSimulationUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: SizedBox(
            width: 80,
            height: 80,
            child: CircularProgressIndicator(strokeWidth: 6),
          ),
        ),
        const SizedBox(height: 36),
        Text(
          _simulationText,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(value: _analysisProgress),
        const SizedBox(height: 8),
        Text(
          "% ${( _analysisProgress * 100).toInt()} tamamlandı",
          style: const TextStyle(color: Colors.grey),
          textAlign: TextAlign.center,
        )
      ],
    );
  }
}

// --- ANA UYGULAMA PANELİ (DASHBOARD) ---
class HomeScreen extends StatelessWidget {
  final UserProfile profile;
  final Map<String, String> moodLogs;
  final Map<String, int> dailyLogs;
  final String languageCode;
  final Function(UserProfile) onProfileUpdated;
  final Function(String) onLanguageChanged;
  final Function(String, String) onMoodUpdated;
  final int totalSessions;
  final int totalMinutes;
  final int rewardStars;

  const HomeScreen({
    super.key,
    required this.profile,
    required this.moodLogs,
    required this.dailyLogs,
    required this.languageCode,
    required this.onProfileUpdated,
    required this.onLanguageChanged,
    required this.onMoodUpdated,
    required this.totalSessions,
    required this.totalMinutes,
    required this.rewardStars,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations(Locale(languageCode));
    final timerService = TimerService();
    final currentQuote = QuotesService().getRandomQuote(profile, languageCode);

    // Time-of-day aware greeting
    final int hour = DateTime.now().hour;
    String greeting;
    if (languageCode == 'tr') {
      if (hour >= 6 && hour < 12) {
        greeting = "Günaydın";
      } else if (hour >= 12 && hour < 18) {
        greeting = "İyi günler";
      } else if (hour >= 18 && hour < 22) {
        greeting = "İyi akşamlar";
      } else {
        greeting = "İyi geceler";
      }
    } else {
      if (hour >= 6 && hour < 12) {
        greeting = "Good morning";
      } else if (hour >= 12 && hour < 17) {
        greeting = "Good afternoon";
      } else if (hour >= 17 && hour < 22) {
        greeting = "Good evening";
      } else {
        greeting = "Good night";
      }
    }

    final String displayName = profile.name.isNotEmpty ? profile.name : (languageCode == 'tr' ? 'Kullanıcı' : 'User');
    final String capitalizedName = displayName.substring(0, 1).toUpperCase() + displayName.substring(1);
    final String targetProfessionText = profile.targetProfession.isNotEmpty ? profile.targetProfession : (languageCode == 'tr' ? 'Hedefin' : 'Your Goal');

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.translate('app_title')),
        actions: [
          IconButton(
            icon: const Icon(Icons.language),
            onPressed: () {
              final nextLang = languageCode == 'tr' ? 'en' : 'tr';
              onLanguageChanged(nextLang);
            },
          ),
          IconButton(
            icon: const Icon(Icons.workspace_premium, color: Colors.amber),
            onPressed: () => _showPremiumModal(context),
          )
        ],
      ),
      body: ListenableBuilder(
        listenable: timerService,
        builder: (context, _) {
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Karşılama Kartı
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary.withOpacity(0.15),
                          Theme.of(context).colorScheme.secondary.withOpacity(0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "$greeting, $capitalizedName! 👋",
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                languageCode == 'tr'
                                    ? "Bugün $targetProfessionText olma yolunda harika bir gün!"
                                    : "Today is a great day to become a $targetProfessionText!",
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (rewardStars > 0) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.amber.withOpacity(0.4)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.star, color: Colors.amber, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  "$rewardStars",
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Dinamik Motivasyon
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.bolt, color: Colors.amber),
                            const SizedBox(width: 8),
                            Text(
                              profile.isPremium ? "🔥 PREMIUM MOTİVASYON" : "💡 GÜNLÜK MOTİVASYON",
                              style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1, fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          currentQuote,
                          style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Zamanlayıcı Kadranı
                  Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 200,
                          height: 200,
                          child: CircularProgressIndicator(
                            value: timerService.progressPercentage(profile),
                            strokeWidth: 8,
                            backgroundColor: Colors.white12,
                            valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).colorScheme.primary),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              timerService.formattedTime,
                              style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _getModeLabel(timerService.currentMode, loc),
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Kontroller
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          if (timerService.currentStatus == TimerStatus.running) {
                            timerService.pauseTimer();
                          } else {
                            timerService.startTimer(profile, languageCode);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          shape: const CircleBorder(),
                          padding: const EdgeInsets.all(18),
                          backgroundColor: Theme.of(context).colorScheme.primary,
                        ),
                        child: Icon(
                          timerService.currentStatus == TimerStatus.running
                              ? Icons.pause
                              : Icons.play_arrow,
                          size: 28,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(width: 20),
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 24),
                        onPressed: () {
                          timerService.resetTimer(profile);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Çalışmayı Bitir Söz Ver
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        timerService.pauseTimer();
                        _showExitPromiseDialog(context);
                      },
                      icon: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                      label: const Text(
                        "Çalışmayı Bitir & Söz Ver",
                        style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.redAccent.withOpacity(0.08),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // İstatistikler
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatBox(
                          context,
                          totalSessions.toString(),
                          loc.translate('stats_total_sessions'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatBox(
                          context,
                          totalMinutes.toString(),
                          loc.translate('stats_total_minutes'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatBox(
                          context,
                          "⭐ $rewardStars",
                          languageCode == 'tr' ? 'Yıldızlar' : 'Stars',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Haftalık Grafik
                  _buildWeeklyChartCard(context),
                  const SizedBox(height: 24),

                  // NEW: AYLIK RUH HALİ TAKVİMİ
                  _buildMonthlyMoodCalendar(context, loc),
                  const SizedBox(height: 24),

                  // Bugünün Emoji Takipçisi
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 16),
                  Text(
                    loc.translate('stats_daily_mood'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    loc.translate('stats_mood_question'),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMoodButton(context, '😭', 1, loc.translate('mood_unproductive')),
                      _buildMoodButton(context, '😴', 2, loc.translate('mood_tired')),
                      _buildMoodButton(context, '🧠', 3, loc.translate('mood_normal')),
                      _buildMoodButton(context, '🔥', 4, loc.translate('mood_efficient')),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!profile.isPremium) ...[
              AdBannerWidget(isPremium: profile.isPremium),
              const SizedBox(height: 8),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _showSettingsModal(context),
                icon: const Icon(Icons.settings, size: 20),
                label: const Text("Özelleştir ve Hatırlatıcılar"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getModeLabel(TimerMode mode, AppLocalizations loc) {
    switch (mode) {
      case TimerMode.focus:
        return loc.translate('timer_focus');
      case TimerMode.shortBreak:
        return loc.translate('timer_short_break');
      case TimerMode.longBreak:
        return loc.translate('timer_long_break');
    }
  }

  Widget _buildStatBox(BuildContext context, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.w600),
          )
        ],
      ),
    );
  }

  Widget _buildWeeklyChartCard(BuildContext context) {
    // Son 7 günün tarihlerini hesapla
    final now = DateTime.now();
    final List<Map<String, dynamic>> weeklyStats = [];
    
    // TR/EN Gün kısaltmaları
    final List<String> trDays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    final List<String> enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final List<String> dayLabels = languageCode == 'tr' ? trDays : enDays;

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dateKey = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
      final count = dailyLogs[dateKey] ?? 0;
      
      // Haftanın günü (DateTime.weekday: 1 = Pazartesi, 7 = Pazar)
      final weekdayIndex = date.weekday - 1; 
      weeklyStats.add({
        'day': dayLabels[weekdayIndex],
        'count': count,
      });
    }

    // Maksimum seans sayısını bulup yüksekliği oranlamak için kullan (en az 5 olsun)
    int maxCount = 5;
    for (var stat in weeklyStats) {
      if (stat['count'] > maxCount) {
        maxCount = stat['count'];
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            languageCode == 'tr' ? "HAFTALIK ÇALIŞMA GRAFİĞİ" : "WEEKLY ACTIVITY CHART",
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5, color: Colors.grey),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: weeklyStats.map((stat) {
                final double percent = (stat['count'] as int) / maxCount.toDouble();
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      stat['count'].toString(),
                      style: TextStyle(fontSize: 9, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 16,
                      height: (percent * 60).clamp(3.0, 60.0),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                            blurRadius: 4,
                          )
                        ]
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      stat['day'] as String,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  ],
                );
              }).toList(),
            ),
          )
        ],
      ),
    );
  }

  // NEW: AYLIK RUH HALİ TAKVİMİ WIDGET TASARIMI
  Widget _buildMonthlyMoodCalendar(BuildContext context, AppLocalizations loc) {
    final now = DateTime.now();
    final year = now.year;
    final month = now.month;

    // Ay adı
    final List<String> trMonths = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
    ];
    final List<String> enMonths = [
      '', 'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final String monthName = languageCode == 'tr' ? trMonths[month] : enMonths[month];

    // Ayın kaç gün çektiğini bulmak
    final int daysInMonth = DateTime(year, month + 1, 0).day;

    // Ayın ilk gününün haftanın hangi günü olduğunu bulmak (1 = Pazartesi, 7 = Pazar)
    // startOffset: ilk gün pazartesiyse 0, salıysa 1, ..., pazarsa 6
    final int firstWeekday = DateTime(year, month, 1).weekday;
    final int startOffset = firstWeekday - 1;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                languageCode == 'tr' ? "AYLIK RUH HALİ TAKVİMİ" : "MONTHLY MOOD CALENDAR",
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5, color: Colors.grey),
              ),
              Text(
                "$monthName $year",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Gün İsimleri
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: (languageCode == 'tr' 
                ? ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz']
                : ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'])
              .map((e) => SizedBox(
                width: 32,
                child: Text(e, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              )).toList(),
          ),
          const SizedBox(height: 8),
          // Gün Hücreleri
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: daysInMonth + startOffset,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (context, index) {
              if (index < startOffset) {
                return const SizedBox.shrink();
              }
              final int day = index - startOffset + 1;
              final String dateKey = "$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}";
              final String? mood = moodLogs[dateKey];
              final bool isToday = day == now.day && month == now.month && year == now.year;

              return GestureDetector(
                onTap: () {
                  _showRetroactiveMoodSelector(context, dateKey, day, monthName);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: mood != null ? Colors.white.withOpacity(0.06) : Colors.white.withOpacity(0.02),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isToday ? Theme.of(context).colorScheme.primary : Colors.white12,
                      width: isToday ? 1.5 : 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: mood != null
                      ? Text(mood, style: const TextStyle(fontSize: 16))
                      : Text(day.toString(), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ),
              );
            },
          )
        ],
      ),
    );
  }

  void _showRetroactiveMoodSelector(BuildContext context, String dateKey, int day, String monthName) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                languageCode == 'tr' 
                    ? "Ruh Halini Güncelle ($day $monthName)"
                    : "Update Mood ($monthName $day)",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildRetroEmojiBtn(context, dateKey, '😭'),
                  _buildRetroEmojiBtn(context, dateKey, '😴'),
                  _buildRetroEmojiBtn(context, dateKey, '🧠'),
                  _buildRetroEmojiBtn(context, dateKey, '🔥'),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRetroEmojiBtn(BuildContext context, String dateKey, String emoji) {
    return GestureDetector(
      onTap: () {
        onMoodUpdated(dateKey, emoji);
        Navigator.pop(context);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          shape: BoxShape.circle,
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 28)),
      ),
    );
  }

  Widget _buildMoodButton(BuildContext context, String emoji, int score, String label) {
    return GestureDetector(
      onTap: () {
        final now = DateTime.now();
        final String todayKey = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
        onMoodUpdated(todayKey, emoji);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              languageCode == 'tr'
                  ? "Ruh Halin Kaydedildi: $emoji ($label)"
                  : "Mood Saved: $emoji ($label)",
            ),
          ),
        );
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              shape: BoxShape.circle,
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey)),
        ],
      ),
    );
  }

  void _showExitPromiseDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Çalışmaya Dönme Sözü Ver",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.redAccent),
              ),
              const SizedBox(height: 12),
              const Text(
                "Çalışmayı bitirmeden önce, hedefine sadık kalmak için bir sonraki çalışma zamanına söz ver. Bu sözün kilit ekranında hatırlatılacaktır!",
                style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.45),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildPresetButton(context, "2 Saat Sonra", 2),
                  _buildPresetButton(context, "Yarın Sabah", 12),
                  _buildPresetButton(context, "24 Saat Sonra", 24),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPresetButton(BuildContext context, String text, int hours) {
    return ElevatedButton(
      onPressed: () {
        final targetTime = DateTime.now().add(Duration(hours: hours)).millisecondsSinceEpoch;
        onProfileUpdated(
          profile.copyWith(
            isPromiseActive: true,
            promiseTime: targetTime,
          ),
        );
        Navigator.pop(context);
      },
      style: ElevatedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      child: Text(text, style: const TextStyle(fontSize: 11)),
    );
  }

  // UPGRADED: ODAKLANMA VE MOLA SÜRELERİNİ ÖZELLEŞTİREBİLEN AYARLAR PANELE
  void _showSettingsModal(BuildContext context) {
    double tempFocus = profile.focusDuration.toDouble();
    double tempShort = profile.shortBreakDuration.toDouble();
    double tempLong = profile.longBreakDuration.toDouble();
    
    final time1Controller = TextEditingController(text: profile.reminderTime1);
    final time2Controller = TextEditingController(text: profile.reminderTime2);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24.0,
                right: 24.0,
                top: 24.0,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "Özelleştirme & Hatırlatıcılar",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    
                    // SÜRE AYARLARI SÜZGEÇLERİ
                    const Text(
                      "ZAMANLAYICI ÖZELLEŞTİRME (DAKİKA)",
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    _buildSlider(
                      "Odaklanma Süresi",
                      tempFocus,
                      5,
                      60,
                      5,
                      (val) => setModalState(() => tempFocus = val),
                    ),
                    _buildSlider(
                      "Kısa Ara",
                      tempShort,
                      1,
                      20,
                      1,
                      (val) => setModalState(() => tempShort = val),
                    ),
                    _buildSlider(
                      "Uzun Ara",
                      tempLong,
                      5,
                      45,
                      5,
                      (val) => setModalState(() => tempLong = val),
                    ),
                    
                    const SizedBox(height: 16),
                    const Text(
                      "ÇAĞRI SAATLERİ",
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: time1Controller,
                            decoration: const InputDecoration(labelText: "1. Çağrı Saati", border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: time2Controller,
                            decoration: const InputDecoration(labelText: "2. Çağrı Saati", border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        onProfileUpdated(
                          profile.copyWith(
                            focusDuration: tempFocus.toInt(),
                            shortBreakDuration: tempShort.toInt(),
                            longBreakDuration: tempLong.toInt(),
                            reminderTime1: time1Controller.text,
                            reminderTime2: time2Controller.text,
                          ),
                        );
                        // Zamanlayıcıyı yeni süreyle sıfırla
                        TimerService().resetTimer(profile);
                        Navigator.pop(context);
                      },
                      child: const Text("Ayarları Kaydet", style: TextStyle(fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSlider(String label, double val, double min, double max, double step, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
            Text("${val.toInt()} dk", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
          ],
        ),
        Slider(
          value: val,
          min: min,
          max: max,
          divisions: ((max - min) / step).toInt(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  void _showPremiumModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141311),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final loc = AppLocalizations(Locale(languageCode));
        return Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    loc.translate('premium_upgrade'),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
                  ),
                  const Icon(Icons.workspace_premium, color: Color(0xFFD4AF37), size: 24),
                ],
              ),
              const SizedBox(height: 24),
              Text(loc.translate('premium_ad_free'), style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 10),
              Text(loc.translate('premium_themes'), style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 10),
              Text(loc.translate('premium_toxic_quotes'), style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 28),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD4AF37),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  onProfileUpdated(
                    profile.copyWith(
                      isPremium: true,
                      selectedTheme: 'premium_gold',
                    ),
                  );
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Premium Aktif Edildi.")),
                  );
                },
                child: Text(
                  loc.translate('premium_buy_button'),
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                ),
              )
            ],
          ),
        );
      },
    );
  }
}

// --- GERİ DÖNME SÖZÜ KİLİT EKRANI (FULL-SCREEN LOCKOUT OVERLAY) ---
class PromiseLockscreen extends StatefulWidget {
  final UserProfile profile;
  final String languageCode;
  final VoidCallback onReleasePromise;

  const PromiseLockscreen({
    super.key,
    required this.profile,
    required this.languageCode,
    required this.onReleasePromise,
  });

  @override
  State<PromiseLockscreen> createState() => _PromiseLockscreenState();
}

class _PromiseLockscreenState extends State<PromiseLockscreen> {
  late Timer _timer;
  String _timeString = "00:00:00";
  late String _lockscreenQuote;

  @override
  void initState() {
    super.initState();
    _lockscreenQuote = QuotesService().getRandomQuote(widget.profile, widget.languageCode);
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final int now = DateTime.now().millisecondsSinceEpoch;
      final int target = widget.profile.promiseTime ?? now;
      final int diff = target - now;

      if (diff <= 0) {
        _timer.cancel();
        widget.onReleasePromise();
      } else {
        final int hrs = diff ~/ (1000 * 60 * 60);
        final int mins = (diff % (1000 * 60 * 60)) ~/ (1000 * 60);
        final int secs = (diff % (1000 * 60)) ~/ 1000;
        
        if (mounted) {
          setState(() {
            _timeString = "${hrs.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String rawName = widget.profile.name.isNotEmpty ? widget.profile.name : "Dostum";
    final String name = rawName.substring(0, 1).toUpperCase() + rawName.substring(1);
    final String profession = widget.profile.targetProfession.isNotEmpty ? widget.profile.targetProfession : "başarı";

    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        backgroundColor: Colors.black.withOpacity(0.96),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.lock_clock,
                  color: Colors.redAccent,
                  size: 64,
                ),
                const SizedBox(height: 24),
                const Text(
                  "Sözün Kilitlendi!",
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  "$name, $profession olmak için geri döneceğine söz verdin. Şimdi zihnini dinlendirme vakti.",
                  style: const TextStyle(fontSize: 14, color: Colors.grey, height: 1.45),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 36),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Text(
                    _timeString,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: Colors.redAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                Text(
                  "\"$_lockscreenQuote\"",
                  style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                OutlinedButton.icon(
                  onPressed: widget.onReleasePromise,
                  icon: const Icon(Icons.check, color: Colors.greenAccent),
                  label: const Text(
                    "Sözümü Tut / Derse Erken Dön",
                    style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    side: const BorderSide(color: Colors.greenAccent),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
