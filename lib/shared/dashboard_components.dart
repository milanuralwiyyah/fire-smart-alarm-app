part of '../screens/dashboard_screen.dart';

class _ThresholdSettingsCard extends StatefulWidget {
  const _ThresholdSettingsCard({this.friendlyNames = false});

  final bool friendlyNames;

  @override
  State<_ThresholdSettingsCard> createState() => _ThresholdSettingsCardState();
}

class _ThresholdSettingsCardState extends State<_ThresholdSettingsCard> {
  String _selectedDevice = 'ESP32_001';
  bool _saving = false;

  String get _documentId =>
      _selectedDevice == 'ESP32_001' ? 'esp32-lab-01' : 'esp32-lab-02';

  Future<void> _editThreshold({
    required int smokeWarning,
    required int smokeDanger,
    required double temperatureWarning,
    required double temperatureDanger,
  }) async {
    final result = await showDialog<Map<String, num>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ThresholdEditDialog(
        currentSmokeWarning: smokeWarning,
        currentSmokeDanger: smokeDanger,
        currentTemperatureWarning: temperatureWarning,
        currentTemperatureDanger: temperatureDanger,
        accent: _accent,
      ),
    );

    if (!mounted || result == null) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('alarm-control')
          .doc(_documentId)
          .set({
            // Pertahankan nama field MQ-2 agar kompatibel dengan konfigurasi lama.
            'thresholdWarning': result['smokeWarning'],
            'thresholdDanger': result['smokeDanger'],
            'temperatureWarning': result['temperatureWarning'],
            'temperatureDanger': result['temperatureDanger'],
            'thresholdUpdatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (!mounted) return;
      await _showCenteredSuccess(
        context,
        'Threshold MQ-2 dan DHT22 berhasil disimpan.',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan threshold: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance
        .collection('alarm-control')
        .doc(_documentId);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE1DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pengaturan Threshold Sensor',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF35211E),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Atur batas Warning dan Danger untuk sensor MQ-2 dan suhu DHT22.',
            style: TextStyle(fontSize: 10, color: Color(0xFF887A73)),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _selectedDevice,
            style: TextStyle(
              fontSize: MediaQuery.sizeOf(context).width < 900 ? 14 : 12,
              color: const Color(0xFF352725),
            ),
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Pilih area',
              labelStyle: const TextStyle(fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: [
              DropdownMenuItem(
                value: 'ESP32_001',
                child: Text(widget.friendlyNames ? 'Area Depan' : 'ESP32_001'),
              ),
              DropdownMenuItem(
                value: 'ESP32_002',
                child: Text(
                  widget.friendlyNames ? 'Area Belakang' : 'ESP32_002',
                ),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _selectedDevice = value);
            },
          ),
          const SizedBox(height: 14),
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: ref.snapshots(),
            builder: (context, snapshot) {
              final data = snapshot.data?.data() ?? <String, dynamic>{};
              final smokeWarning =
                  (data['thresholdWarning'] as num?)?.toInt() ?? 450;
              final smokeDanger =
                  (data['thresholdDanger'] as num?)?.toInt() ?? 600;
              final temperatureWarning =
                  (data['temperatureWarning'] as num?)?.toDouble() ?? 40.0;
              final temperatureDanger =
                  (data['temperatureDanger'] as num?)?.toDouble() ?? 55.0;
              final smokeValid =
                  smokeWarning > 0 &&
                  smokeWarning < smokeDanger &&
                  smokeDanger <= 4095;
              final temperatureValid =
                  temperatureWarning >= 0 &&
                  temperatureWarning < temperatureDanger &&
                  temperatureDanger <= 100;
              final shownSmokeWarning = smokeValid ? smokeWarning : 450;
              final shownSmokeDanger = smokeValid ? smokeDanger : 600;
              final shownTemperatureWarning = temperatureValid
                  ? temperatureWarning
                  : 40.0;
              final shownTemperatureDanger = temperatureValid
                  ? temperatureDanger
                  : 55.0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'MQ-2 • Asap/Gas',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _settingsInfoCard(
                    Icons.check_circle,
                    'Normal',
                    'Asap di bawah $shownSmokeWarning ppm',
                    Colors.green,
                  ),
                  _settingsInfoCard(
                    Icons.warning_amber_rounded,
                    'Warning',
                    'Asap mulai $shownSmokeWarning hingga ${shownSmokeDanger - 1} ppm',
                    Colors.orange,
                  ),
                  _settingsInfoCard(
                    Icons.warning_rounded,
                    'Danger',
                    'Asap $shownSmokeDanger ppm atau lebih',
                    Colors.red,
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'DHT22 • Suhu',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _settingsInfoCard(
                    Icons.check_circle,
                    'Normal',
                    'Suhu di bawah ${shownTemperatureWarning.toStringAsFixed(1)} °C',
                    Colors.green,
                  ),
                  _settingsInfoCard(
                    Icons.warning_amber_rounded,
                    'Warning',
                    'Suhu mulai ${shownTemperatureWarning.toStringAsFixed(1)} hingga kurang dari ${shownTemperatureDanger.toStringAsFixed(1)} °C',
                    Colors.orange,
                  ),
                  _settingsInfoCard(
                    Icons.warning_rounded,
                    'Danger',
                    'Suhu ${shownTemperatureDanger.toStringAsFixed(1)} °C atau lebih',
                    Colors.red,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _accent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _saving || snapshot.hasError
                          ? null
                          : () => _editThreshold(
                              smokeWarning: shownSmokeWarning,
                              smokeDanger: shownSmokeDanger,
                              temperatureWarning: shownTemperatureWarning,
                              temperatureDanger: shownTemperatureDanger,
                            ),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.edit, color: Colors.white),
                      label: Text(
                        _saving ? 'Menyimpan...' : 'Ubah Threshold Sensor',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!widget.friendlyNames)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Dokumen: alarm-control/$_documentId',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black45,
                        ),
                      ),
                    ),
                  if (snapshot.hasError)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Gagal membaca konfigurasi threshold.',
                        style: TextStyle(fontSize: 11, color: Colors.red),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class MobileSettingsScreen extends StatelessWidget {
  const MobileSettingsScreen({
    super.key,
    this.embedded = false,
    required this.notificationsEnabled,
    required this.onNotificationsChanged,
    this.onBack,
  });

  final bool embedded;
  final bool notificationsEnabled;
  final ValueChanged<bool> onNotificationsChanged;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final connectionRef = FirebaseFirestore.instance
        .collection('alarm-control')
        .doc('esp32-lab-01');

    return Scaffold(
      backgroundColor: embedded ? const Color(0xFFFBF4EC) : _background,
      appBar: embedded
          ? null
          : AppBar(
              backgroundColor: _background,
              elevation: 0,
              centerTitle: true,
              title: const Text(
                'Pengaturan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Row(
                children: [
                  Material(
                    color: const Color(0xFFFCE4E6),
                    borderRadius: BorderRadius.circular(12),
                    child: IconButton(
                      tooltip: 'Kembali ke Beranda',
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Color(0xFF8B3A35),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengaturan Sistem',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF35211E),
                          ),
                        ),
                        Text(
                          'Konfigurasi dan konektivitas perangkat',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF887A73),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                children: [
                  const SizedBox(height: 10),
                  const _ThresholdSettingsCard(friendlyNames: true),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEDE3DC)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Notifikasi',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF35211E),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Peringatan Warning dan Danger',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF887A73),
                                ),
                              ),
                              Text(
                                'Push notification aplikasi',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFF887A73),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: notificationsEnabled,
                          activeColor: const Color(0xFF3B9B70),
                          onChanged: onNotificationsChanged,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEDE3DC)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Koneksi sistem',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF35211E),
                          ),
                        ),
                        const SizedBox(height: 9),
                        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          stream: connectionRef.snapshots(),
                          builder: (context, snapshot) {
                            final connected =
                                snapshot.hasData && !snapshot.hasError;
                            return _mobileSettingsLine(
                              'Firebase Firestore',
                              snapshot.hasError
                                  ? 'Tidak tersambung'
                                  : connected
                                  ? 'Tersambung'
                                  : 'Memeriksa...',
                              snapshot.hasError
                                  ? Colors.red
                                  : connected
                                  ? const Color(0xFF3B9B70)
                                  : Colors.orange,
                            );
                          },
                        ),
                        const Divider(height: 16),
                        _mobileSettingsLine(
                          'Sinkronisasi',
                          'Realtime',
                          const Color(0xFF887A73),
                        ),
                        const Divider(height: 16),
                        _mobileHeartbeatRow('Area Depan', 'esp32-lab-01'),
                        const SizedBox(height: 10),
                        _mobileHeartbeatRow('Area Belakang', 'esp32-lab-02'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEDE3DC)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tentang aplikasi',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF35211E),
                          ),
                        ),
                        SizedBox(height: 10),
                        _MobileAboutLine(
                          label: 'Sistem',
                          value: 'Fire Smart Alarm',
                        ),
                        Divider(height: 15),
                        _MobileAboutLine(
                          label: 'Lokasi',
                          value: 'Laboratorium Komputer',
                        ),
                        Divider(height: 15),
                        _MobileAboutLine(
                          label: 'Perangkat',
                          value: 'ESP32 • DHT22 • MQ-2',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEDE3DC)),
                    ),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: const Icon(
                          Icons.logout_rounded,
                          color: Colors.red,
                        ),
                        title: const Text(
                          'Logout',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.red,
                          ),
                        ),
                        subtitle: const Text(
                          'Keluar dari akun Fire Smart Alarm',
                          style: TextStyle(fontSize: 10),
                        ),
                        onTap: () async {
                          final shouldLogout = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('Logout'),
                              content: const Text(
                                'Apakah kamu yakin ingin keluar dari akun?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, false),
                                  child: const Text('Batal'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, true),
                                  child: const Text('Logout'),
                                ),
                              ],
                            ),
                          );

                          if (shouldLogout == true) {
                            await FirebaseAuth.instance.signOut();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _mobileSettingsLine(String label, String value, Color valueColor) => Row(
  children: [
    Expanded(
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, color: Color(0xFF887A73)),
      ),
    ),
    Text(
      value,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: valueColor,
      ),
    ),
  ],
);

Widget _mobileHeartbeatRow(String deviceLabel, String documentId) {
  final ref = FirebaseFirestore.instance
      .collection('alarm-control')
      .doc(documentId);
  return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: ref.snapshots(),
    builder: (context, snapshot) {
      final data = snapshot.data?.data() ?? <String, dynamic>{};
      final lastSeen = data['lastSeen'];
      final lastSeenDate = lastSeen is Timestamp ? lastSeen.toDate() : null;
      final online =
          lastSeenDate != null &&
          DateTime.now().difference(lastSeenDate).inSeconds <= 30;
      final label = snapshot.hasError
          ? 'Gagal membaca'
          : lastSeenDate == null
          ? 'Belum tersedia'
          : online
          ? 'Online'
          : 'Offline';
      final color = snapshot.hasError
          ? Colors.red
          : online
          ? const Color(0xFF3B9B70)
          : Colors.orange;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _mobileSettingsLine('Heartbeat $deviceLabel', label, color),
          if (lastSeenDate != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Terakhir diperbarui ${_formatDateTime(lastSeenDate)}',
                style: const TextStyle(fontSize: 9, color: Color(0xFF887A73)),
              ),
            ),
        ],
      );
    },
  );
}

class _MobileAboutLine extends StatelessWidget {
  const _MobileAboutLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: const TextStyle(fontSize: 10, color: Color(0xFF887A73)),
        ),
      ),
      Text(
        value,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Color(0xFF35211E),
        ),
      ),
    ],
  );
}

Widget _settingsInfoCard(
  IconData icon,
  String title,
  String description,
  Color color,
) => Container(
  width: double.infinity,
  margin: const EdgeInsets.only(bottom: 10),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: const Color(0xFFEDE1DF)),
  ),
  child: Row(
    children: [
      Icon(icon, color: color, size: 24),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              description,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    ],
  ),
);
Widget _sideItem(
  IconData icon,
  String label,
  bool selected,
  VoidCallback onTap,
) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
  child: Material(
    color: selected ? Colors.white.withValues(alpha: 0.20) : Colors.transparent,
    borderRadius: BorderRadius.circular(10),
    child: ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      selected: selected,
      selectedTileColor: Colors.transparent,
      leading: Icon(icon, color: Colors.white),
      title: Text(label, style: const TextStyle(color: Colors.white)),
      onTap: onTap,
    ),
  ),
);
Widget _desktopHistoryTable(List<Reading> readings) {
  return Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE8DEDC)),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: DataTable(
            showCheckboxColumn: false,
            columnSpacing: 18,
            headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF0EE)),
            headingTextStyle: const TextStyle(
              fontSize: 11,
              color: Colors.black87,
            ),
            dataTextStyle: const TextStyle(fontSize: 11, color: Colors.black87),
            dataRowMinHeight: 36,
            dataRowMaxHeight: 40,
            headingRowHeight: 38,
            columns: const [
              DataColumn(label: Text('Waktu')),
              DataColumn(label: Text('Area')),
              DataColumn(label: Text('Temperature (°C)')),
              DataColumn(label: Text('Humidity (%)')),
              DataColumn(label: Text('Smoke')),
              DataColumn(label: Text('Status')),
            ],
            rows: readings.map((r) {
              final status = r.status.toUpperCase();
              final color = _statusColor(status);
              return DataRow(
                onSelectChanged: (_) => _openReadingDetail(context, r),
                cells: [
                  DataCell(Text(_formatDateTime(r.timestamp))),
                  DataCell(
                    Text(
                      r.deviceId == 'ESP32_001'
                          ? 'Area Depan'
                          : r.deviceId == 'ESP32_002'
                          ? 'Area Belakang'
                          : 'Area lainnya',
                    ),
                  ),
                  DataCell(
                    Text(r.dhtValid ? r.temperature.toStringAsFixed(1) : '—'),
                  ),
                  DataCell(
                    Text(r.dhtValid ? r.humidity.toStringAsFixed(1) : '—'),
                  ),
                  DataCell(Text(r.smoke.toStringAsFixed(0))),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        _statusLabel(status),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    ),
  );
}

void _openReadingDetail(BuildContext context, Reading r) {
  final status = r.status.toUpperCase();
  final color = _statusColor(status);

  final area = r.deviceId == 'ESP32_001'
      ? 'Area Depan'
      : r.deviceId == 'ESP32_002'
      ? 'Area Belakang'
      : 'Area lainnya';

  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        backgroundColor: const Color(0xFFFAF5F5),
        appBar: AppBar(
          title: const Text('Detail Riwayat Sensor'),
          backgroundColor: const Color(0xFF94332C),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 750),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.sensors, size: 48, color: color),
                        const SizedBox(height: 12),
                        Text(
                          area,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(r.deviceId),
                        const SizedBox(height: 16),
                        Chip(
                          label: Text(
                            _statusLabel(status),
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          backgroundColor: color.withValues(alpha: 0.14),
                        ),
                        const SizedBox(height: 12),
                        Text(_formatDateTime(r.timestamp)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Informasi Pembacaan Sensor',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Card(
                  color: Colors.white,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.thermostat,
                          color: Colors.red,
                        ),
                        title: const Text('Suhu'),
                        trailing: Text(
                          r.dhtValid
                              ? '${r.temperature.toStringAsFixed(1)} °C'
                              : 'Tidak tersedia',
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(
                          Icons.water_drop,
                          color: Colors.blue,
                        ),
                        title: const Text('Kelembapan'),
                        trailing: Text(
                          r.dhtValid
                              ? '${r.humidity.toStringAsFixed(1)}%'
                              : 'Tidak tersedia',
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.air, color: Colors.orange),
                        title: const Text('Indikasi Asap/Gas'),
                        trailing: Text(r.smoke.toStringAsFixed(0)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF94332C),
                    padding: const EdgeInsets.all(16),
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Kembali ke Riwayat'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _AlarmControlCard extends StatefulWidget {
  const _AlarmControlCard({this.friendlyNames = false});

  final bool friendlyNames;

  @override
  State<_AlarmControlCard> createState() => _AlarmControlCardState();
}

class _AlarmControlCardState extends State<_AlarmControlCard> {
  String _selectedDevice = 'ESP32_001';
  bool _sending = false;

  String get _documentId =>
      _selectedDevice == 'ESP32_001' ? 'esp32-lab-01' : 'esp32-lab-02';

  Future<void> _sendCommand(
    DocumentReference<Map<String, dynamic>> ref,
    bool nextEnabled,
  ) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await ref.set({
        'alarmEnabled': nextEnabled,
        'commandStatus': 'pending',
        'commandUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Perintah gagal dikirim: $e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance
        .collection('alarm-control')
        .doc(_documentId);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE1DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kontrol Alarm',
            style: TextStyle(
              fontSize: MediaQuery.sizeOf(context).width < 900 ? 14 : 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _selectedDevice,
            style: TextStyle(
              fontSize: MediaQuery.sizeOf(context).width < 900 ? 14 : 12,
              color: const Color(0xFF352725),
            ),
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Pilih area',
              labelStyle: TextStyle(
                fontSize: MediaQuery.sizeOf(context).width < 900 ? 14 : 12,
              ),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            items: [
              DropdownMenuItem(
                value: 'ESP32_001',
                child: Text(widget.friendlyNames ? 'Area Depan' : 'ESP32_001'),
              ),
              DropdownMenuItem(
                value: 'ESP32_002',
                child: Text(
                  widget.friendlyNames ? 'Area Belakang' : 'ESP32_002',
                ),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _selectedDevice = value);
            },
          ),
          const SizedBox(height: 10),
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: ref.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Gagal membaca kontrol: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: _accent),
                );
              }

              final data = snapshot.data!.data() ?? <String, dynamic>{};
              final enabled = data['alarmEnabled'] as bool? ?? true;
              final commandStatus =
                  data['commandStatus'] as String? ?? 'unknown';
              final buzzerStatus = data['buzzerStatus'] as bool?;
              final lastSeen = data['lastSeen'];
              final lastSeenDate = lastSeen is Timestamp
                  ? lastSeen.toDate()
                  : null;
              final online =
                  lastSeenDate != null &&
                  DateTime.now().difference(lastSeenDate).inSeconds <= 30;

              String feedbackText;
              Color feedbackColor;
              if (!online) {
                feedbackText = widget.friendlyNames
                    ? 'Perangkat tidak merespons / belum mengirim sinyal.'
                    : 'ESP32 tidak merespons / belum mengirim heartbeat';
                feedbackColor = Colors.red;
              } else if (commandStatus == 'pending' ||
                  commandStatus == 'received') {
                feedbackText = commandStatus == 'pending'
                    ? (widget.friendlyNames
                          ? 'Perintah terkirim, menunggu perangkat...'
                          : 'Perintah terkirim, menunggu ESP32...')
                    : (widget.friendlyNames
                          ? 'Perangkat menerima perintah, sedang menerapkan...'
                          : 'ESP32 menerima perintah, sedang menerapkan...');
                feedbackColor = Colors.orange;
              } else if (commandStatus == 'success') {
                feedbackText = enabled
                    ? (widget.friendlyNames
                          ? 'Perangkat mengonfirmasi alarm aktif'
                          : 'ESP32 mengonfirmasi pengaturan alarm ON')
                    : (widget.friendlyNames
                          ? 'Perangkat mengonfirmasi alarm nonaktif'
                          : 'ESP32 mengonfirmasi pengaturan alarm OFF');
                feedbackColor = Colors.green;
              } else {
                feedbackText = widget.friendlyNames
                    ? 'Perangkat online'
                    : 'ESP32 online';
                feedbackColor = Colors.blueGrey;
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        enabled
                            ? Icons.notifications_active
                            : Icons.notifications_off,
                        color: enabled ? _accent : Colors.red,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              enabled
                                  ? 'Alarm diaktifkan'
                                  : 'Alarm dinonaktifkan',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Pengaturan buzzer saat kondisi Danger',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _sending
                          ? null
                          : () => _sendCommand(ref, !enabled),
                      icon: Icon(
                        enabled
                            ? Icons.notifications_off
                            : Icons.notifications_active,
                      ),
                      label: Text(
                        _sending
                            ? 'Mengirim perintah...'
                            : enabled
                            ? 'Matikan Buzzer'
                            : 'Aktifkan Buzzer',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.circle, size: 9, color: feedbackColor),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          feedbackText,
                          style: TextStyle(fontSize: 11, color: feedbackColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    buzzerStatus == null
                        ? 'Output buzzer: belum ada konfirmasi'
                        : widget.friendlyNames
                        ? 'Status buzzer: ${buzzerStatus ? "AKTIF" : "MATI"}'
                        : 'Output buzzer ESP32: ${buzzerStatus ? "AKTIF" : "MATI"}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (!widget.friendlyNames)
                    Text(
                      'Dokumen: alarm-control/$_documentId',
                      style: const TextStyle(
                        fontSize: 9,
                        color: Colors.black45,
                      ),
                    ),
                  const Text(
                    'Status Danger dan LED merah tetap mengikuti sensor meskipun buzzer dimatikan.',
                    style: TextStyle(fontSize: 9, color: Colors.red),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.repository});
  final ReadingRepository repository;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _selectedCount = 20;
  String _selectedHistoryDevice = 'Semua perangkat';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Riwayat Suhu',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
      body: StreamBuilder<List<Reading>>(
        stream: widget.repository.getReadings(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }
          if (snapshot.hasError) {
            return _message(
              'Riwayat tidak dapat dibaca',
              'Periksa koneksi internet dan pengaturan Firebase.\n${snapshot.error}',
            );
          }
          final allReadings = snapshot.data ?? [];
          if (allReadings.isEmpty) {
            return _message(
              'Belum ada riwayat',
              'Data sensor akan tampil setelah tersedia di Firebase.',
            );
          }
          final deviceIds =
              allReadings
                  .map(
                    (reading) => reading.deviceId.trim().isEmpty
                        ? 'Perangkat tanpa ID'
                        : reading.deviceId.trim(),
                  )
                  .toSet()
                  .toList()
                ..sort();
          final selectedDevice =
              _selectedHistoryDevice == 'Semua perangkat' ||
                  deviceIds.contains(_selectedHistoryDevice)
              ? _selectedHistoryDevice
              : 'Semua perangkat';
          final filteredReadings = selectedDevice == 'Semua perangkat'
              ? allReadings
              : allReadings
                    .where(
                      (reading) =>
                          (reading.deviceId.trim().isEmpty
                              ? 'Perangkat tanpa ID'
                              : reading.deviceId.trim()) ==
                          selectedDevice,
                    )
                    .toList();
          final readings = filteredReadings.take(_selectedCount).toList();
          final chartReadings = readings.reversed.toList();
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width >= 900
                      ? 1400
                      : 560,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                  children: [
                    _sectionTitle('Pilih perangkat'),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 280,
                      child: DropdownButtonFormField<String>(
                        value: selectedDevice,
                        isExpanded: true,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF352725),
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFFFFBFA),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color(0xFF9E5148),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color(0xFF9E5148),
                            ),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'Semua perangkat',
                            child: Text(
                              'Semua perangkat',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          ...deviceIds.map(
                            (id) => DropdownMenuItem(
                              value: id,
                              child: Text(
                                id,
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null)
                            setState(() => _selectedHistoryDevice = value);
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle('Pilih jumlah data'),
                    const SizedBox(height: 12),
                    Row(
                      children: [20, 50, 100].map((dataCount) {
                        final selected = _selectedCount == dataCount;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: dataCount == 100 ? 0 : 10,
                            ),
                            child: ChoiceChip(
                              label: Center(child: Text('$dataCount')),
                              selected: selected,
                              showCheckmark: false,
                              selectedColor: _accent,
                              backgroundColor: _cardColor,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide.none,
                              ),
                              onSelected: (_) {
                                setState(() => _selectedCount = dataCount);
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    _buildChartCard(chartReadings, height: 220),
                    const SizedBox(height: 24),
                    _sectionTitle('Daftar riwayat (${readings.length} data)'),
                    const SizedBox(height: 12),
                    if (MediaQuery.sizeOf(context).width >= 900)
                      _desktopHistoryTable(readings)
                    else
                      ...readings.asMap().entries.map(
                        (entry) =>
                            _buildHistoryCard(entry.value, entry.key + 1),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

Widget _sectionTitle(String title) {
  return Text(
    title,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: Colors.black87,
    ),
  );
}

Widget _message(String title, String subtitle) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.sensors, size: 48, color: _accent),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(subtitle, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

Widget _buildDeviceSummaryCard(Reading reading) {
  final status = reading.status.toLowerCase();
  final Color statusColor = status == 'danger'
      ? Colors.red
      : status == 'warning'
      ? Colors.orange
      : Colors.green;
  final String statusLabel = status == 'danger'
      ? 'DANGER'
      : status == 'warning'
      ? 'WARNING'
      : 'NORMAL';

  Widget metric(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.72),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: _accent),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: statusColor.withOpacity(0.35)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.memory, color: _accent, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                reading.deviceId.isEmpty
                    ? 'Perangkat tanpa ID'
                    : reading.deviceId,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.13),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            metric(
              'Suhu',
              '${reading.temperature.toStringAsFixed(1)} °C',
              Icons.thermostat,
            ),
            const SizedBox(width: 8),
            metric(
              'Kelembapan',
              '${reading.humidity.toStringAsFixed(1)} %',
              Icons.water_drop,
            ),
            const SizedBox(width: 8),
            metric('Asap', reading.smoke.toStringAsFixed(0), Icons.cloud),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            const Icon(Icons.access_time, size: 13, color: Colors.black45),
            const SizedBox(width: 5),
            Text(
              'Update: ${_formatDateTime(reading.timestamp)}',
              style: const TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _buildStatusCard(Reading reading) {
  final status = reading.status.toUpperCase();
  final statusColor = _statusColor(status);
  final statusIcon = status == 'DANGER'
      ? Icons.warning_rounded
      : status == 'WARNING'
      ? Icons.warning_amber_rounded
      : Icons.check_circle;
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
    decoration: BoxDecoration(
      color: _statusCardColor,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.10),
          blurRadius: 5,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      children: [
        const Icon(
          Icons.local_fire_department,
          size: 36,
          color: Color(0xFFF44336),
        ),
        const SizedBox(height: 4),
        const Text(
          'STATUS SISTEM',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Icon(statusIcon, size: 25, color: statusColor),
        const SizedBox(height: 2),
        Text(
          _statusLabel(status),
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: statusColor,
          ),
        ),
      ],
    ),
  );
}

Widget _buildSensorCard({
  required IconData icon,
  required String title,
  required String value,
}) {
  return Container(
    constraints: const BoxConstraints(minHeight: 92),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(17),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.10),
          blurRadius: 5,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 27, color: _accent),
        const SizedBox(height: 5),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _buildMq2Card(Reading reading) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(17),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.10),
          blurRadius: 5,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(Icons.air, size: 27, color: _accent),
        const SizedBox(height: 5),
        const Text(
          'MQ-2 Smoke',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          reading.smoke.toStringAsFixed(0),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    ),
  );
}

Widget _buildInfoCard({
  required IconData icon,
  required String title,
  required String value,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(15),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.08),
          blurRadius: 4,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        Icon(icon, size: 17, color: Colors.black54),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 9, color: Colors.black45),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildChartCard(List<Reading> readings, {required double height}) {
  final labels = readings.isEmpty
      ? <String>[]
      : <String>[
          _formatTime(readings.first.timestamp),
          if (readings.length > 2)
            _formatTime(readings[readings.length ~/ 2].timestamp),
          if (readings.length > 1) _formatTime(readings.last.timestamp),
        ];
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Suhu (°C)',
          style: TextStyle(
            fontSize: 11,
            color: Colors.black54,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: height,
          width: double.infinity,
          child: readings.length < 2
              ? const Center(
                  child: Text(
                    'Grafik memerlukan minimal 2 data.',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                )
              : CustomPaint(
                  painter: _TemperatureChartPainter(
                    readings.map((r) => r.temperature).toList(),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: labels
              .map(
                (label) => Text(
                  label,
                  style: const TextStyle(fontSize: 10, color: Colors.black54),
                ),
              )
              .toList(),
        ),
      ],
    ),
  );
}

class _MobileMetricPainter extends CustomPainter {
  _MobileMetricPainter(this.values, this.color);
  final List<double> values;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.isEmpty) return;
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final span = (max - min).abs() < 0.0001 ? 1.0 : max - min;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * size.width / (values.length - 1);
      final y =
          size.height - 8 - ((values[i] - min) / span) * (size.height - 16);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..color = color.withValues(alpha: .12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MobileMetricPainter old) =>
      old.values != values || old.color != color;
}

class _TemperatureChartPainter extends CustomPainter {
  _TemperatureChartPainter(this.values);
  final List<double> values;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.isEmpty) return;
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final range = (maxValue - minValue).abs() < 0.1 ? 1.0 : maxValue - minValue;
    const padding = 12.0;
    final chartHeight = size.height - padding * 2;
    final gridPaint = Paint()
      ..color = const Color(0xFFD8C9C6)
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = padding + chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = padding + chartHeight * (1 - (values[i] - minValue) / range);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final linePaint = Paint()
      ..color = _accent
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _TemperatureChartPainter oldDelegate) {
    if (oldDelegate.values.length != values.length) return true;
    for (var i = 0; i < values.length; i++) {
      if (oldDelegate.values[i] != values[i]) return true;
    }
    return false;
  }
}

Widget _buildHistoryCard(Reading reading, int number) {
  final status = reading.status.toUpperCase();
  final statusColor = _statusColor(status);
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(15),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.10),
          blurRadius: 4,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Data #$number',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _statusLabel(status),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, color: Color(0xFFD8C9C6)),
        const SizedBox(height: 12),
        _historyRow(
          icon: Icons.thermostat,
          title: 'Temperature:',
          value: '${reading.temperature.toStringAsFixed(1)} °C',
        ),
        const SizedBox(height: 10),
        _historyRow(
          icon: Icons.water_drop,
          title: 'Humidity:',
          value: '${reading.humidity.toStringAsFixed(1)} %',
        ),
        const SizedBox(height: 10),
        _historyRow(
          icon: Icons.air,
          title: 'MQ-2:',
          value: reading.smoke.toStringAsFixed(0),
        ),
        const SizedBox(height: 10),
        _historyRow(
          icon: Icons.access_time,
          title: 'Waktu:',
          value: _formatDateTime(reading.timestamp),
        ),
      ],
    ),
  );
}

Widget _historyRow({
  required IconData icon,
  required String title,
  required String value,
}) {
  return Row(
    children: [
      Icon(icon, size: 17, color: Colors.black87),
      const SizedBox(width: 10),
      SizedBox(
        width: 105,
        child: Text(
          title,
          style: const TextStyle(fontSize: 13, color: Colors.black87),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
    ],
  );
}

Color _statusColor(String status) {
  if (status == 'DANGER' || status == 'DANGER') return Colors.red;
  if (status == 'WARNING' || status == 'WARNING') return Colors.orange;
  return const Color(0xFF4CAF50);
}

String _statusLabel(String status) {
  if (status == 'DANGER' || status == 'DANGER') return 'Danger';
  if (status == 'WARNING' || status == 'WARNING') return 'Warning';
  return 'Normal';
}

String _formatDateTime(DateTime dateTime) {
  return '${dateTime.day.toString().padLeft(2, '0')}/'
      '${dateTime.month.toString().padLeft(2, '0')}/'
      '${dateTime.year} '
      '${dateTime.hour.toString().padLeft(2, '0')}:'
      '${dateTime.minute.toString().padLeft(2, '0')}:'
      '${dateTime.second.toString().padLeft(2, '0')}';
}

String _formatTime(DateTime dateTime) {
  return '${dateTime.hour.toString().padLeft(2, '0')}.'
      '${dateTime.minute.toString().padLeft(2, '0')}';
}
