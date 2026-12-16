import 'dart:ui' show DartPluginRegistrant;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:flutter_background_service/flutter_background_service.dart';

import 'firebase_options.dart';

import 'screens/web_dashboard_screen.dart';
import 'screens/mobile_dashboard_screen.dart';
import 'screens/login_screen.dart';

import 'services/notification_service.dart';
import 'services/background_service.dart';

// ============================================
// FIREBASE MESSAGING BACKGROUND HANDLER
// ============================================

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint('================================');
  debugPrint('FCM BACKGROUND DITERIMA');
  debugPrint('Message ID: ${message.messageId}');
  debugPrint('Data: ${message.data}');
  debugPrint('================================');

  // Jika pesan memiliki notification payload,
  // Android akan menangani tampilannya di background.
  // Ini mencegah notifikasi tampil dua kali.
  if (message.notification != null) {
    debugPrint(
      'Notification payload terdeteksi. '
      'Notifikasi ditangani Android.',
    );
    return;
  }

  // Mengambil status dari data FCM.
  final status = (message.data['status'] ?? '')
      .toString()
      .toLowerCase();

  if (status.isEmpty) {
    debugPrint('Status tidak ditemukan pada pesan FCM.');
    return;
  }

  try {
    // Inisialisasi local notification pada background isolate.
    await NotificationService.initializeLocalNotifications();

    // Menampilkan notifikasi berdasarkan status sensor.
    await NotificationService.showStatusNotification(
      status: status,
      title: message.data['title']?.toString(),
      body: message.data['body']?.toString(),
      temperature: double.tryParse(
        message.data['temperature']?.toString() ?? '',
      ),
      smoke: double.tryParse(
        message.data['smoke']?.toString() ?? '',
      ),
    );

    debugPrint(
      'Notifikasi background berhasil diproses.',
    );
  } catch (e, stackTrace) {
    debugPrint(
      'Gagal menampilkan notifikasi background: $e',
    );
    debugPrint('$stackTrace');
  }
}

// ============================================
// MAIN
// ============================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Meminta izin notifikasi pada web dan mobile saat aplikasi pertama dibuka.
  // Pada web, browser akan menampilkan dialog izin jika belum pernah dipilih.
  await NotificationService.initialize();

  if (!kIsWeb) {
    // Registrasi handler FCM background.
    // Harus dilakukan sebelum runApp().
    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );

    // Mendengarkan notifikasi ketika aplikasi terbuka.
    NotificationService.listenToForegroundMessages();

    // Berlangganan FCM ketika pengguna login.
  // Berhenti berlangganan ketika pengguna logout.
  FirebaseAuth.instance.authStateChanges().listen((user) async {
  try {
    if (user != null) {
      await NotificationService.subscribeToAlarmTopic();
      debugPrint('Berhasil berlangganan notifikasi Fire Smart Alarm.');
    } else {
      await NotificationService.unsubscribeFromAlarmTopic();
      debugPrint('Berhenti berlangganan notifikasi Fire Smart Alarm.');
    }
  } catch (e) {
    debugPrint('Gagal mengatur langganan notifikasi: $e');
  }
  });

  }

  // Konfigurasi background service Android.
  if (!kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android) {
    await initializeBackgroundService();
  }

  runApp(const FireSmartAlarmApp());
}

// ============================================
// FIRE SMART ALARM APP
// ============================================

class FireSmartAlarmApp extends StatelessWidget {
  const FireSmartAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fire Smart Alarm',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

// ============================================
// AUTH GATE
// ============================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Menunggu status autentikasi.
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Jika pengguna sudah login.
        if (snapshot.hasData) {
          return const AuthenticatedDashboard();
        }

        // Jika pengguna belum login.
        return const LoginScreen();
      },
    );
  }
}

// ============================================
// AUTHENTICATED DASHBOARD
// ============================================

class AuthenticatedDashboard extends StatefulWidget {
  const AuthenticatedDashboard({super.key});

  @override
  State<AuthenticatedDashboard> createState() =>
      _AuthenticatedDashboardState();
}

class _AuthenticatedDashboardState
    extends State<AuthenticatedDashboard> {
  @override
  void initState() {
    super.initState();

    _startBackgroundService();
  }

  // Menjalankan background service Android.
  Future<void> _startBackgroundService() async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      final service = FlutterBackgroundService();

      final isRunning = await service.isRunning();

      if (!isRunning) {
        service.startService();

        debugPrint(
          'Background Service berhasil dimulai.',
        );
      } else {
        debugPrint(
          'Background Service sudah berjalan.',
        );
      }
    } catch (e) {
      debugPrint(
        'Gagal menjalankan Background Service: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return kIsWeb
        ? const WebDashboardScreen()
        : const MobileDashboardScreen();
  }
}