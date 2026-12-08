
import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

// ============================================
// KONFIGURASI BACKGROUND SERVICE
// ============================================

const String serviceChannelId = 'fire_smart_alarm_service';

const String sensorCollection = 'fire-activity';

const List<String> deviceIds = [
  'ESP32_001',
  'ESP32_002',
];

const Duration checkInterval = Duration(seconds: 15);

const Duration offlineTimeout = Duration(seconds: 30);

final FlutterLocalNotificationsPlugin localNotifications =
    FlutterLocalNotificationsPlugin();

// Mencegah pemeriksaan berjalan bersamaan.
bool _isChecking = false;

// ============================================
// INISIALISASI BACKGROUND SERVICE
// ============================================

Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel =
      AndroidNotificationChannel(
    serviceChannelId,
    'Pemantauan Fire Smart Alarm',
    description: 'Layanan pemantauan sensor Fire Smart Alarm',
    importance: Importance.low,
    playSound: false,
  );

  final androidPlugin = localNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  await androidPlugin?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: backgroundServiceStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: serviceChannelId,
      initialNotificationTitle: 'Fire Smart Alarm',
      initialNotificationContent: 'Pemantauan sensor aktif',
      foregroundServiceNotificationId: 888,
      foregroundServiceTypes: [
        AndroidForegroundType.dataSync,
      ],
    ),
    iosConfiguration: IosConfiguration(),
  );
}

// ============================================
// BACKGROUND SERVICE START
// ============================================

@pragma('vm:entry-point')
void backgroundServiceStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  const androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  await localNotifications.initialize(
    settings: const InitializationSettings(
      android: androidSettings,
    ),
  );

  if (service is AndroidServiceInstance) {
    await service.setAsForegroundService();
  }

  Timer? monitoringTimer;

  service.on('stopService').listen((event) {
    monitoringTimer?.cancel();
    service.stopSelf();
  });

  // Pemeriksaan pertama saat service dimulai.
  await _checkSensorStatus();

  // Pemeriksaan berkala setiap 15 detik.
  monitoringTimer = Timer.periodic(
    checkInterval,
    (timer) async {
      if (service is AndroidServiceInstance) {
        if (!await service.isForegroundService()) {
          return;
        }
      }

      await _checkSensorStatus();
    },
  );
}

// ============================================
// PEMERIKSAAN DATA SENSOR
// ============================================

Future<void> _checkSensorStatus() async {
  if (_isChecking) return;

  _isChecking = true;

  try {
    // Ambil hanya satu dokumen terbaru untuk setiap perangkat.
    // Sebelumnya service membaca 50 dokumen setiap 15 detik, padahal
    // pemeriksaan status hanya membutuhkan data terbaru masing-masing ESP32.
    final latestSnapshots = await Future.wait(
      deviceIds.map((deviceId) {
        return FirebaseFirestore.instance
            .collection(sensorCollection)
            .where('deviceId', isEqualTo: deviceId)
            .orderBy('timestamp', descending: true)
            .limit(1)
            .get();
      }),
    );

    final Map<String, QueryDocumentSnapshot<Map<String, dynamic>>>
        latestByDevice = {};

    for (var i = 0; i < deviceIds.length; i++) {
      final docs = latestSnapshots[i].docs;
      if (docs.isNotEmpty) {
        latestByDevice[deviceIds[i]] = docs.first;
      }
    }

    if (latestByDevice.isEmpty) {
      debugPrint('Belum ada data sensor di Firestore.');
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    // Memeriksa masing-masing ESP32.
    for (final deviceId in deviceIds) {
      final latestDocument = latestByDevice[deviceId];

      if (latestDocument == null) {
        debugPrint('Belum ditemukan data untuk $deviceId.');
        continue;
      }

      final data = latestDocument.data();

      // ========================================
      // 1. PEMERIKSAAN TIMESTAMP
      // ========================================

      final timestamp = data['timestamp'];

      if (timestamp is! Timestamp) {
        debugPrint('Timestamp tidak valid: $deviceId');
        continue;
      }

      final lastSeen = timestamp.toDate();

      final now = DateTime.now();

      final dataAge = now.difference(lastSeen);

      final isOffline = dataAge > offlineTimeout;

      debugPrint(
        '$deviceId | '
        'Umur data: ${dataAge.inSeconds} detik | '
        'Status koneksi: ${isOffline ? 'OFFLINE' : 'ONLINE'}',
      );

      // ========================================
      // 2. PEMERIKSAAN ONLINE / OFFLINE
      // ========================================

      final connectionKey = 'connection_status_$deviceId';

      final previousConnectionStatus =
          prefs.getString(connectionKey);

      final currentConnectionStatus =
          isOffline ? 'offline' : 'online';

      // Simpan status koneksi terbaru.
      await prefs.setString(
        connectionKey,
        currentConnectionStatus,
      );

      if (previousConnectionStatus != currentConnectionStatus) {
        if (currentConnectionStatus == 'offline') {
          // Perangkat tidak mengirim data lebih dari 30 detik.
          await _showConnectionNotification(
            deviceId: deviceId,
            isOffline: true,
          );
        } else if (previousConnectionStatus == 'offline') {
          // Perangkat kembali mengirim data.
          await _showConnectionNotification(
            deviceId: deviceId,
            isOffline: false,
          );
        }
      }

      // Jika perangkat Offline, jangan memproses
      // status sensor dari data lama.
      if (isOffline) continue;

      // ========================================
      // 3. PEMERIKSAAN WARNING DAN DANGER
      // ========================================

      final status =
          (data['status'] ?? 'normal')
              .toString()
              .toLowerCase();

      final previousStatus =
          prefs.getString('last_status_$deviceId');

      if (previousStatus == status) {
        continue;
      }

      await prefs.setString(
        'last_status_$deviceId',
        status,
      );

      if (status != 'warning' && status != 'danger') {
        continue;
      }

      final smoke =
          (data['smoke'] as num?)?.toDouble() ?? 0;

      final temperature =
          (data['temperature'] as num?)?.toDouble() ?? 0;

      final isDanger = status == 'danger';

      await localNotifications.show(
        id: deviceId.hashCode,
        title: isDanger
            ? 'DANGER! Fire Smart Alarm'
            : 'Peringatan Fire Smart Alarm',
        body:
            '$deviceId | '
            'Suhu: ${temperature.toStringAsFixed(1)}°C | '
            'Asap: ${smoke.toStringAsFixed(0)}',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            isDanger
                ? 'fire_smart_alarm_danger'
                : 'fire_smart_alarm_warning',
            isDanger
                ? 'Danger - Alarm Kebakaran'
                : 'Warning - Peringatan',
            channelDescription: 'Peringatan kondisi sensor',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(
              isDanger ? 'danger_alarm' : 'warning_alarm',
            ),
          ),
        ),
      );

      debugPrint(
        'Notifikasi $status berhasil dikirim untuk $deviceId.',
      );
    }
  } catch (e, stackTrace) {
    debugPrint('Background monitoring error: $e');
    debugPrint('$stackTrace');
  } finally {
    _isChecking = false;
  }
}

// ============================================
// NOTIFIKASI ONLINE DAN OFFLINE
// ============================================

Future<void> _showConnectionNotification({
  required String deviceId,
  required bool isOffline,
}) async {
  await localNotifications.show(
    id: '${deviceId}_connection'.hashCode,
    title: isOffline
        ? 'Peringatan! ESP32 Offline'
        : 'ESP32 Kembali Online',
    body: isOffline
        ? '$deviceId tidak mengirim data sensor lebih dari 30 detik. Periksa koneksi perangkat.'
        : '$deviceId kembali terhubung. Pemantauan sensor aktif.',
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        isOffline
            ? 'fire_smart_alarm_offline'
            : 'fire_smart_alarm_online',
        isOffline
            ? 'ESP32 Offline'
            : 'ESP32 Online',
        channelDescription: isOffline
            ? 'Notifikasi perangkat ESP32 terputus'
            : 'Notifikasi perangkat ESP32 kembali terhubung',
        importance: isOffline
            ? Importance.max
            : Importance.defaultImportance,
        priority: isOffline
            ? Priority.high
            : Priority.defaultPriority,
        playSound: isOffline,
        sound: isOffline
            ? const RawResourceAndroidNotificationSound(
                'warning_alarm',
              )
            : null,
        enableVibration: isOffline,
      ),
    ),
  );

  debugPrint(
    'Notifikasi ${isOffline ? 'OFFLINE' : 'ONLINE'} '
    'dikirim untuk $deviceId.',
  );
}