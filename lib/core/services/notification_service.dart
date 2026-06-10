import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../../models/user_profile.dart';

import 'quotes_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  /// Bildirim Servisini Başlatır
  Future<void> initialize() async {
    tz_data.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Kullanıcı bildirime tıkladığında tetiklenecek olaylar
      },
    );
  }

  /// Pomodoro süresi bittiğinde anlık bildirim gösterir
  Future<void> showTimerCompleteNotification({
    required bool isBreak,
    required UserProfile profile,
    required String languageCode,
  }) async {
    final String title = isBreak ? "Mola Bitti!" : "Seans Tamamlandı!";
    
    // Her bittiğinde dinamik olarak farklı motivasyon sözünü gövdeye ekle
    final String body = QuotesService().getRandomQuote(profile, languageCode);

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'pomodoro_timer_channel',
      'Pomodoro Zamanlayıcı',
      channelDescription: 'Zamanlayıcı tamamlandığında tetiklenen bildirimler',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      0, // Zamanlayıcı bildirimi sabit ID
      title,
      body,
      platformDetails,
    );
  }

  /// Kullanıcının ayarladığı 2 farklı saat için günlük hatırlatıcıları planlar
  Future<void> scheduleDailyReminders({
    required UserProfile profile,
    required String languageCode,
  }) async {
    // Önceki tüm planlanmış hatırlatıcıları iptal et (Mükerrer kaydı engeller)
    await cancelAllReminders();

    if (!profile.isOnboarded) return;

    // Saat 1 ve Saat 2 parse ediliyor (Örn: "09:00" -> 9, 0)
    final time1Parts = profile.reminderTime1.split(":");
    final int hour1 = int.parse(time1Parts[0]);
    final int minute1 = int.parse(time1Parts[1]);

    final time2Parts = profile.reminderTime2.split(":");
    final int hour2 = int.parse(time2Parts[0]);
    final int minute2 = int.parse(time2Parts[1]);

    // 1. Hatırlatıcıyı Planla
    await _scheduleDailyNotification(
      id: 101,
      hour: hour1,
      minute: minute1,
      title: "Çalışma Vakti Geldi!",
      profile: profile,
      languageCode: languageCode,
    );

    // 2. Hatırlatıcıyı Planla
    await _scheduleDailyNotification(
      id: 102,
      hour: hour2,
      minute: minute2,
      title: "Hedefine Odaklan!",
      profile: profile,
      languageCode: languageCode,
    );
  }

  /// Belirlenen saatte günlük tekrarlayan bildirim kurar
  Future<void> _scheduleDailyNotification({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required UserProfile profile,
    required String languageCode,
  }) async {
    final String body = QuotesService().getRandomQuote(profile, languageCode);

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Eğer belirlenen saat geçmişse bir sonraki güne ayarla
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'daily_reminder_channel',
      'Akıllı Hatırlatıcılar',
      channelDescription: 'Günlük derse davet bildirimleri',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Günlük tekrarlayan bildirim planlaması
    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      platformDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // Her gün aynı saatte tetikle
    );
  }

  /// Tüm planlanmış bildirimleri iptal et
  Future<void> cancelAllReminders() async {
    await _notificationsPlugin.cancel(101);
    await _notificationsPlugin.cancel(102);
  }
}
