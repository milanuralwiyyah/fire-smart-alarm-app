
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();

  // ==========================================
  // FCM TOPIC
  // ==========================================

  static const String fcmTopic = 'fire_smart_alarm_users';

  // ==========================================
  // NOTIFICATION CHANNEL ID
  // ==========================================

  static const String dangerChannelId =
      'fire_smart_alarm_danger';

  static const String warningChannelId =
      'fire_smart_alarm_warning';

  static const String normalChannelId =
      'fire_smart_alarm_normal';

  static const String offlineChannelId =
      'fire_smart_alarm_offline';

  static const String onlineChannelId =
      'fire_smart_alarm_online';

  // ==========================================
  // ANDROID NOTIFICATION CHANNEL
  // ==========================================

  static const AndroidNotificationChannel _dangerChannel =
      AndroidNotificationChannel(
    dangerChannelId,
    'Danger - Alarm Kebakaran',
    description: 'Notifikasi kondisi bahaya kebakaran',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('danger_alarm'),
    enableVibration: true,
  );

  static const AndroidNotificationChannel _warningChannel =
      AndroidNotificationChannel(
    warningChannelId,
    'Warning - Peringatan',
    description: 'Notifikasi peringatan kondisi sensor',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('warning_alarm'),
    enableVibration: true,
  );

  static const AndroidNotificationChannel _normalChannel =
      AndroidNotificationChannel(
    normalChannelId,
    'Normal - Informasi',
    description: 'Informasi kondisi sensor normal',
    importance: Importance.defaultImportance,
    playSound: false,
  );

  static const AndroidNotificationChannel _offlineChannel =
      AndroidNotificationChannel(
    offlineChannelId,
    'ESP32 Offline',
    description: 'Notifikasi perangkat ESP32 terputus',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('warning_alarm'),
    enableVibration: true,
  );

  static const AndroidNotificationChannel _onlineChannel =
      AndroidNotificationChannel(
    onlineChannelId,
    'ESP32 Online',
    description: 'Notifikasi perangkat ESP32 kembali terhubung',
    importance: Importance.defaultImportance,
    playSound: false,
  );

  // ==========================================
  // INITIALIZE LOCAL NOTIFICATIONS
  // Digunakan juga oleh background handler
  // ==========================================

  static Future<void> initializeLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const initializationSettings = InitializationSettings(
      android: androidSettings,
    );

    await _localPlugin.initialize(
      settings: initializationSettings,
    );

    final androidPlugin = _localPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(_dangerChannel);
    await androidPlugin?.createNotificationChannel(_warningChannel);
    await androidPlugin?.createNotificationChannel(_normalChannel);
    await androidPlugin?.createNotificationChannel(_offlineChannel);
    await androidPlugin?.createNotificationChannel(_onlineChannel);
  }

  // ==========================================
  // INITIALIZE NOTIFICATION
  // ==========================================

  static Future<void> initialize({
    String? webVapidKey,
  }) async {
    // Meminta izin notifikasi.
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      'Status izin notifikasi: ${settings.authorizationStatus}',
    );

    // Local notification hanya tersedia untuk platform mobile.
    if (!kIsWeb) {
      await initializeLocalNotifications();

      // Meminta izin notifikasi Android.
      final androidPlugin = _localPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      await androidPlugin?.requestNotificationsPermission();
    }

    // Mengambil token FCM.
    try {
      String? token;

      if (kIsWeb) {
        if (webVapidKey != null && webVapidKey.isNotEmpty) {
          token = await _messaging.getToken(
            vapidKey: webVapidKey,
          );
        } else {
          debugPrint('VAPID key belum diatur.');
        }
      } else {
        token = await _messaging.getToken();
      }

      debugPrint('TOKEN FCM: $token');
    } catch (e) {
      debugPrint('Gagal mengambil token FCM: $e');
    }

    // Memantau perubahan token FCM.
    _messaging.onTokenRefresh.listen((newToken) {
      debugPrint('FCM TOKEN DIPERBARUI: $newToken');
    });
  }

  // ==========================================
  // FCM TOPIC SUBSCRIPTION
  // ==========================================

  static Future<void> subscribeToAlarmTopic() async {
    if (kIsWeb) return;

    try {
      await _messaging.subscribeToTopic(fcmTopic);

      debugPrint(
        'Berhasil berlangganan FCM: $fcmTopic',
      );
    } catch (e) {
      debugPrint(
        'Gagal berlangganan FCM: $e',
      );
    }
  }

  static Future<void> unsubscribeFromAlarmTopic() async {
    if (kIsWeb) return;

    try {
      await _messaging.unsubscribeFromTopic(fcmTopic);

      debugPrint(
        'Berhenti berlangganan FCM: $fcmTopic',
      );
    } catch (e) {
      debugPrint(
        'Gagal berhenti berlangganan FCM: $e',
      );
    }
  }

  // ==========================================
  // FOREGROUND FCM MESSAGE
  // ==========================================

  static void listenToForegroundMessages() {
    FirebaseMessaging.onMessage.listen(
      (RemoteMessage message) async {
        debugPrint(
          'FCM diterima saat aplikasi terbuka.',
        );

        if (kIsWeb) return;

        final title =
            message.notification?.title ?? 'Fire Smart Alarm';

        final body =
            message.notification?.body ??
                'Ada perubahan status sensor.';

        final status = (message.data['status'] ?? '')
            .toString()
            .toLowerCase();

        late AndroidNotificationDetails androidDetails;

        if (status == 'danger') {
          androidDetails = const AndroidNotificationDetails(
            dangerChannelId,
            'Danger - Alarm Kebakaran',
            channelDescription:
                'Notifikasi kondisi bahaya kebakaran',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(
              'danger_alarm',
            ),
            enableVibration: true,
          );
        } else if (status == 'warning') {
          androidDetails = const AndroidNotificationDetails(
            warningChannelId,
            'Warning - Peringatan',
            channelDescription:
                'Notifikasi peringatan kondisi sensor',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(
              'warning_alarm',
            ),
            enableVibration: true,
          );
        } else if (status == 'normal') {
          androidDetails = const AndroidNotificationDetails(
            normalChannelId,
            'Normal - Informasi',
            channelDescription:
                'Informasi kondisi sensor normal',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            playSound: false,
          );
        } else if (status == 'offline') {
          androidDetails = const AndroidNotificationDetails(
            offlineChannelId,
            'ESP32 Offline',
            channelDescription:
                'Notifikasi perangkat ESP32 terputus',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(
              'warning_alarm',
            ),
            enableVibration: true,
          );
        } else if (status == 'online') {
          androidDetails = const AndroidNotificationDetails(
            onlineChannelId,
            'ESP32 Online',
            channelDescription:
                'Notifikasi perangkat ESP32 kembali terhubung',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            playSound: false,
          );
        } else {
          debugPrint(
            'Status FCM tidak dikenali: $status',
          );
          return;
        }

        await _localPlugin.show(
          id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          title: title,
          body: body,
          notificationDetails: NotificationDetails(
            android: androidDetails,
          ),
        );
      },
    );
  }

  // ==========================================
  // SHOW STATUS NOTIFICATION
  // ==========================================

  static Future<void> showStatusNotification({
    required String status,
    double? temperature,
    double? smoke,
    String? title,
    String? body,
  }) async {
    if (kIsWeb) return;

    final normalizedStatus = status.toLowerCase();

    late AndroidNotificationDetails androidDetails;
    late String notificationTitle;

    if (normalizedStatus == 'danger') {
      notificationTitle =
          'BAHAYA! Fire Smart Alarm';

      androidDetails = const AndroidNotificationDetails(
        dangerChannelId,
        'Danger - Alarm Kebakaran',
        channelDescription:
            'Notifikasi kondisi bahaya kebakaran',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(
          'danger_alarm',
        ),
        enableVibration: true,
      );
    } else if (normalizedStatus == 'warning') {
      notificationTitle =
          'Peringatan Fire Smart Alarm';

      androidDetails = const AndroidNotificationDetails(
        warningChannelId,
        'Warning - Peringatan',
        channelDescription:
            'Notifikasi peringatan kondisi sensor',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(
          'warning_alarm',
        ),
        enableVibration: true,
      );
    } else if (normalizedStatus == 'normal') {
      notificationTitle =
          'Fire Smart Alarm - Normal';

      androidDetails = const AndroidNotificationDetails(
        normalChannelId,
        'Normal - Informasi',
        channelDescription:
            'Informasi kondisi sensor normal',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: false,
      );
    } else if (normalizedStatus == 'offline') {
      notificationTitle =
          'Peringatan! ESP32 Offline';

      androidDetails = const AndroidNotificationDetails(
        offlineChannelId,
        'ESP32 Offline',
        channelDescription:
            'Notifikasi perangkat ESP32 terputus',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(
          'warning_alarm',
        ),
        enableVibration: true,
      );
    } else if (normalizedStatus == 'online') {
      notificationTitle =
          'ESP32 Kembali Online';

      androidDetails = const AndroidNotificationDetails(
        onlineChannelId,
        'ESP32 Online',
        channelDescription:
            'Notifikasi perangkat ESP32 kembali terhubung',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: false,
      );
    } else {
      debugPrint(
        'Status notifikasi tidak dikenali: $status',
      );
      return;
    }

    // Membuat isi notifikasi secara otomatis.
    final notificationBody = body ??
        'Suhu: ${temperature?.toStringAsFixed(1) ?? '-'}°C | '
        'Asap: ${smoke?.toStringAsFixed(0) ?? '-'}';

    await _localPlugin.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title ?? notificationTitle,
      body: notificationBody,
      notificationDetails: NotificationDetails(
        android: androidDetails,
      ),
    );

    debugPrint(
      'Notifikasi $normalizedStatus berhasil ditampilkan.',
    );
  }

  // ==========================================
  // TEST DANGER NOTIFICATION
  // ==========================================

  static Future<void> testDangerNotification() async {
    await showStatusNotification(
      status: 'danger',
      temperature: 45.0,
      smoke: 350,
      title: 'DANGER! Fire Smart Alarm',
      body: 'Ini adalah tes notifikasi bahaya.',
    );
  }
}