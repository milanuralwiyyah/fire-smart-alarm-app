import 'package:flutter/material.dart';
import 'dashboard_screen.dart';

/// Entry point khusus Flutter Web. UI dan state inti tetap menggunakan
/// dashboard bersama agar fitur yang sudah berjalan tidak terduplikasi.
class WebDashboardScreen extends StatelessWidget {
  const WebDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => const DashboardScreen(webMode: true);
}
