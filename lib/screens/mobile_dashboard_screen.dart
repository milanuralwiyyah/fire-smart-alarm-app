import 'package:flutter/material.dart';
import 'dashboard_screen.dart';

/// Entry point khusus Android/Mobile. UI dan state inti tetap menggunakan
/// dashboard bersama agar fitur yang sudah berjalan tidak terduplikasi.
class MobileDashboardScreen extends StatelessWidget {
  const MobileDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => const DashboardScreen(webMode: false);
}
