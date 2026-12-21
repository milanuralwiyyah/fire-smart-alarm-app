part of 'dashboard_screen.dart';

extension _DashboardWebUi on _DashboardScreenState {
  String _webDeviceName(String id) {
    if (id == 'ESP32_001') return 'Area Depan';
    if (id == 'ESP32_002') return 'Area Belakang';
    return 'Area lainnya';
  }

  Widget _buildWebLatestReadings(
    List<Reading> readings,
    List<Reading> history, {
    bool headerOnly = false,
  }) {
    final ordered = [...readings]
      ..sort((a, b) => a.deviceId.compareTo(b.deviceId));
    final ids = ordered.map((r) => r.deviceId).toSet().toList();
    const all = 'Semua perangkat';
    final selected = ids.contains(_selectedDetailDevice)
        ? _selectedDetailDevice
        : all;
    final visible = ordered
        .where((r) => selected == all || r.deviceId == selected)
        .toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final filter = DropdownButtonFormField<String>(
          value: selected,
          isExpanded: true,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          items: [
            const DropdownMenuItem(value: all, child: Text('Semua Area')),
            ...ids.map(
              (id) => DropdownMenuItem(
                value: id,
                child: Text(
                  _webDeviceName(id),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _selectedDetailDevice = value);
          },
        );
        const heading = Text(
          'Kondisi Laboratorium',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        );
        final width = constraints.maxWidth >= 820
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (headerOnly) ...[
              if (constraints.maxWidth < 580)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [heading, const SizedBox(height: 10), filter],
                )
              else
                Row(
                  children: [
                    const Expanded(child: heading),
                    const SizedBox(width: 12),
                    SizedBox(width: 220, child: filter),
                  ],
                ),
              const SizedBox(height: 12),
            ] else ...[
              if (visible.isEmpty)
                const Text('Belum ada pembacaan sensor.')
              else
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final reading in visible)
                      SizedBox(width: width, child: _webReadingCard(reading)),
                    if (visible.length == 1 && selected != all)
                      SizedBox(
                        width: width,
                        child: _WebMetricChart(
                          title: 'Tren Temperature (°C)',
                          color: const Color(0xFF9E342F),
                          readings:
                              (history
                                      .where(
                                        (r) =>
                                            r.deviceId == selected &&
                                            r.dhtValid,
                                      )
                                      .toList()
                                    ..sort(
                                      (a, b) =>
                                          b.timestamp.compareTo(a.timestamp),
                                    ))
                                  .take(5)
                                  .toList()
                                  .reversed
                                  .toList(),
                          value: (r) => r.temperature,
                          compact: true,
                        ),
                      ),
                  ],
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _webReadingCard(Reading reading) {
    return _WebFreshnessBuilder(
      builder: (now) {
        final age = now.difference(reading.timestamp);
        final stale = age > const Duration(minutes: 5);
        final elapsed = age.isNegative ? Duration.zero : age;
        final status = reading.status.toUpperCase();
        final color = stale
            ? Colors.grey.shade700
            : status == 'NORMAL'
            ? Colors.green.shade800
            : status == 'WARNING'
            ? Colors.orange.shade900
            : status == 'DANGER'
            ? Colors.red.shade800
            : Colors.grey.shade700;
        final label = stale
            ? 'Perangkat tidak aktif'
            : status == 'NORMAL'
            ? 'Normal'
            : status == 'WARNING'
            ? 'Warning'
            : status == 'DANGER'
            ? 'Danger'
            : 'Tidak diketahui';
        // UI freshness hint only; not a device connectivity test.
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _cardColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _webDeviceName(reading.deviceId),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Data terakhir: ${_formatDateTime(reading.timestamp)}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              Text(
                '${elapsed.inDays > 0
                    ? '${elapsed.inDays} hari ${elapsed.inHours % 24} jam'
                    : elapsed.inHours > 0
                    ? '${elapsed.inHours} jam ${elapsed.inMinutes % 60} menit'
                    : elapsed.inMinutes > 0
                    ? '${elapsed.inMinutes} menit ${elapsed.inSeconds % 60} detik'
                    : '${elapsed.inSeconds} detik'} lalu',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              if (stale)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Belum ada pembaruan data sensor (> 5 menit)',
                    style: TextStyle(color: Colors.brown, fontSize: 12),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    "Data sensor terkini",
                    style: TextStyle(color: Colors.green, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      stale ? 'Status perangkat' : 'Status keamanan',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          stale
                              ? Icons.wifi_off
                              : status == 'NORMAL'
                              ? Icons.check_circle
                              : Icons.warning_amber_rounded,
                          color: color,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            label,
                            style: TextStyle(
                              color: color,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                stale
                    ? 'Data pembacaan terakhir (${reading.status})'
                    : 'Data pembacaan terkini',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final count = constraints.maxWidth >= 330
                      ? 3
                      : constraints.maxWidth >= 220
                      ? 2
                      : 1;
                  final width =
                      (constraints.maxWidth - (count - 1) * 8) / count;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: width,
                        child: _buildSensorCard(
                          icon: Icons.thermostat,
                          title: 'Temperature',
                          value: reading.dhtValid
                              ? '${reading.temperature.toStringAsFixed(1)} °C'
                              : 'Tidak tersedia',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _buildSensorCard(
                          icon: Icons.water_drop,
                          title: 'Humidity',
                          value: reading.dhtValid
                              ? '${reading.humidity.toStringAsFixed(1)} %'
                              : 'Tidak tersedia',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _buildSensorCard(
                          icon: Icons.air,
                          title: 'Smoke',
                          value: reading.smoke.toStringAsFixed(0),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWebDashboard({
    required List<Reading> readings,
    required List<Reading> deviceReadings,
    required List<Reading> historyDeviceReadings,
    required List<Reading> reportReadings,
    required bool historyLoading,
    required bool historyHasMore,
    required VoidCallback onLoadMoreHistory,
    required VoidCallback onResetHistory,
    required ValueChanged<String> onHistoryDeviceChanged,
    required bool reportLoading,
    required List<Reading> trend,
    required Reading latest,
    required List<String> historyDeviceIds,
    required String selectedHistoryDevice,
  }) {
    Widget sidebar([VoidCallback? closeMenu]) => Container(
      width: 205,
      color: const Color(0xFF9E342F),
      child: SafeArea(
        child: ListView(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 12, 16),
              child: Row(
                children: [
                  Icon(
                    Icons.local_fire_department,
                    color: Colors.white,
                    size: 30,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Fire Smart Alarm',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 18),
              child: _WebCurrentUserCard(),
            ),
            _sideItem(Icons.dashboard, 'Dashboard', _desktopTab == 0, () {
              if (closeMenu != null) closeMenu();
              _webSetState(() => _desktopTab = 0);
            }),
            _sideItem(Icons.list_alt, 'Riwayat Sensor', _desktopTab == 1, () {
              if (closeMenu != null) closeMenu();
              _webSetState(() => _desktopTab = 1);
            }),
            _sideItem(
              Icons.assessment,
              'Grafik & Laporan',
              _desktopTab == 5,
              () {
                if (closeMenu != null) closeMenu();
                _webSetState(() => _desktopTab = 5);
              },
            ),
            _sideItem(Icons.settings, 'Pengaturan', _desktopTab == 3, () {
              if (closeMenu != null) closeMenu();
              _webSetState(() => _desktopTab = 3);
            }),
            _sideItem(Icons.info, 'Tentang', _desktopTab == 4, () {
              if (closeMenu != null) closeMenu();
              _webSetState(() => _desktopTab = 4);
            }),

            _sideItem(Icons.person_outline, 'Profil', _desktopTab == 6, () {
              if (closeMenu != null) closeMenu();
              _webSetState(() => _desktopTab = 6);
            }),
            const SizedBox(height: 12),

            const Divider(color: Colors.white38, indent: 16, endIndent: 16),
            _sideItem(Icons.logout, 'Logout', false, () async {
              if (closeMenu != null) closeMenu();
              final shouldLogout = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  backgroundColor: const Color(0xFFFFF0EE),
                  title: const Text('Yakin keluar?'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        FirebaseAuth.instance.currentUser?.email ??
                            'Akun pengguna',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      const Text('Peran: Pengguna'),
                      const SizedBox(height: 16),
                      const Text('Kamu akan keluar dari akun ini.'),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Batal'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF9E342F),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              );

              if (shouldLogout == true) {
                await FirebaseAuth.instance.signOut();
              }
            }),
          ],
        ),
      ),
    );

    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: Colors.transparent,
      drawer: wide
          ? null
          : Drawer(
              width: 250,
              child: Builder(
                builder: (drawerContext) =>
                    sidebar(() => Navigator.pop(drawerContext)),
              ),
            ),
      appBar: wide
          ? null
          : AppBar(
              backgroundColor: const Color(0xFF9E342F),
              foregroundColor: Colors.white,
              title: const Text('Fire Smart Alarm'),
            ),
      body: Row(
        children: [
          if (wide) sidebar(),
          Expanded(
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final heading = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _desktopTab == 5
                                  ? 'Grafik & Laporan'
                                  : _desktopTab == 1
                                  ? 'Riwayat Sensor'
                                  : _desktopTab == 2
                                  ? 'Grafik Sensor'
                                  : _desktopTab == 3
                                  ? 'Pengaturan Sistem'
                                  : _desktopTab == 6
                                  ? 'Profil Pengguna'
                                  : _desktopTab == 4
                                  ? 'Tentang Fire Smart Alarm'
                                  : 'Dashboard Pemantauan',
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _desktopTab == 5
                                  ? 'Ringkasan dan analisis pembacaan sensor berdasarkan periode dan status.'
                                  : _desktopTab == 1
                                  ? 'Lihat riwayat pembacaan sensor.'
                                  : _desktopTab == 2
                                  ? 'Pantau perubahan suhu, kelembapan, dan asap.'
                                  : _desktopTab == 3
                                  ? 'Kelola alarm dan batas kondisi sensor.'
                                  : _desktopTab == 6
                                  ? 'Kelola informasi profil pribadi.'
                                  : _desktopTab == 4
                                  ? 'Informasi sistem pemantauan.'
                                  : 'Pantau kondisi keamanan laboratorium.',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        );
                        final clockText = const _WebLiveClock();
                        final clock = Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [_webNotificationBell(), clockText],
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: constraints.maxWidth < 720
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    heading,
                                    const SizedBox(height: 10),
                                    clock,
                                  ],
                                )
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: heading),
                                    const SizedBox(width: 16),
                                    clock,
                                  ],
                                ),
                        );
                      },
                    ),
                  ),

                  if (_desktopTab == 1)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                      child: SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 24,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _sectionTitle('Pilih Area'),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: math.min(
                                    280.0,
                                    MediaQuery.sizeOf(context).width - 64,
                                  ),
                                  child: DropdownButtonFormField<String>(
                                    value: selectedHistoryDevice,
                                    isExpanded: true,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF352725),
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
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
                                          'Semua Area',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      ...historyDeviceIds.map(
                                        (id) => DropdownMenuItem(
                                          value: id,
                                          child: Text(
                                            _webDeviceName(id),
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ],
                                    onChanged: (value) {
                                      if (value != null)
                                        onHistoryDeviceChanged(value);
                                    },
                                  ),

                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_desktopTab == 5 || _desktopTab == 2)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                      child: _buildStickyReportFilter(),
                    ),
                  if (_desktopTab == 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                      child: SizedBox(
                        width: double.infinity,
                        child: _buildWebLatestReadings(
                          deviceReadings,
                          readings,
                          headerOnly: true,
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
                      children: [
                        if (_desktopTab == 0) ...[
                          _buildWebLatestReadings(deviceReadings, readings),
                          const SizedBox(height: 14),
                          _sectionTitle('5 Data Terbaru'),
                          const SizedBox(height: 8),
                          _desktopHistoryTable(
                            (readings
                                    .where(
                                      (r) =>
                                          _selectedDetailDevice ==
                                              'Semua perangkat' ||
                                          !deviceReadings.any(
                                            (d) =>
                                                d.deviceId ==
                                                _selectedDetailDevice,
                                          ) ||
                                          r.deviceId == _selectedDetailDevice,
                                    )
                                    .toList()
                                  ..sort(
                                    (a, b) =>
                                        b.timestamp.compareTo(a.timestamp),
                                  ))
                                .take(5)
                                .toList(),
                          ),
                        ] else if (_desktopTab == 1) ...[
                          const SizedBox(height: 14),
                          _sectionTitle(
'Daftar Riwayat Sensor (15 data per halaman)',
),
const SizedBox(height: 8),
_desktopHistoryTable(
  historyDeviceReadings
      .take(_DashboardScreenState._webHistoryPageSize)
      .toList(),
),
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 12,
                            children: [
                              OutlinedButton(
                                onPressed: historyLoading
                                    ? null
                                    : onResetHistory,
                                child: const Text('Halaman Awal'),
                              ),
                              FilledButton(
                                onPressed: historyLoading || !historyHasMore
                                    ? null
                                    : onLoadMoreHistory,
                                child: const Text('Berikutnya'),
                              ),
                            ],
                          ),
                        ] else if (_desktopTab == 2) ...[
                          _buildReportSection(reportReadings),
                        ] else if (_desktopTab == 3) ...[
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1200),
                              child: LayoutBuilder(
                                builder: (context, c) {
                                  const alarm = _AlarmControlCard(friendlyNames: true);
                                  const limits = _ThresholdSettingsCard(friendlyNames: true);
                                  return c.maxWidth >= 780
                                      ? const Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(flex: 2, child: alarm),
                                            SizedBox(width: 16),
                                            Expanded(flex: 3, child: limits),
                                          ],
                                        )
                                      : const Column(
                                          children: [
                                            alarm,
                                            SizedBox(height: 16),
                                            limits,
                                          ],
                                        );
                                },
                              ),
                            ),
                          ),
                        ] else if (_desktopTab == 4) ...[
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1000),
                              child: LayoutBuilder(
                                builder: (context, c) {
                                  final brand = Card(
                                    color: Colors.white,
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(18),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF9E342F),
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                            child: const Icon(
                                              Icons.local_fire_department,
                                              color: Colors.white,
                                              size: 52,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          const Text(
                                            'Fire Smart Alarm',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 21,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'Sistem Peringatan Dini Kebakaran Laboratorium',
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                  const description = Card(
                                    color: Colors.white,
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Tentang Sistem',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(height: 12),
                                          Text(
                                            'Membantu pengguna memantau suhu, kelembapan, dan Smoke di laboratorium.',
                                          ),
                                          SizedBox(height: 12),
                                          Text(
                                            'Memberikan peringatan dini terhadap indikasi potensi kebakaran. Tetap ikuti prosedur keselamatan laboratorium.',
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                  return Column(
                                    children: [
                                      if (c.maxWidth >= 650)
                                        IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              SizedBox(
                                                width: (c.maxWidth - 16) / 2,
                                                child: brand,
                                              ),
                                              const SizedBox(width: 16),
                                              SizedBox(
                                                width: (c.maxWidth - 16) / 2,
                                                child: description,
                                              ),
                                            ],
                                          ),
                                        )
                                      else ...[
                                        brand,
                                        const SizedBox(height: 12),
                                        description,
                                      ],
                                      const SizedBox(height: 16),
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 12,
                                        children: [
                                          for (final item in [
                                            (
                                              Icons.monitor_heart_outlined,
                                              'Pemantauan',
                                            ),
                                            (
                                              Icons.warning_amber_rounded,
                                              'Peringatan Dini',
                                            ),
                                            (
                                              Icons.description_outlined,
                                              'Laporan',
                                            ),
                                          ])
                                            SizedBox(
                                              width: c.maxWidth >= 650
                                                  ? (c.maxWidth - 24) / 3
                                                  : c.maxWidth,
                                              child: Card(
                                                color: Colors.white,
                                                child: Padding(
                                                  padding: const EdgeInsets.all(
                                                    20,
                                                  ),
                                                  child: Column(
                                                    children: [
                                                      Icon(
                                                        item.$1,
                                                        color: const Color(
                                                          0xFF9E342F,
                                                        ),
                                                        size: 30,
                                                      ),
                                                      const SizedBox(
                                                        height: 10,
                                                      ),
                                                      Text(
                                                        item.$2,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ] else if (_desktopTab == 6) ...[
                          const _WebProfile(),
                        ] else if (_desktopTab == 5) ...[
                          _buildReportSection(reportReadings),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _webNotificationBell() {
    final unread = _webAlerts.where((a) => !a.read).length;
    return IconButton(
      tooltip: 'Notifikasi ($unread baru)',
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_outlined, color: Color(0xFF9E342F)),
          if (unread > 0)
            Positioned(
              right: -6,
              top: -5,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$unread',
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ),
        ],
      ),
      onPressed: () {
        showDialog<void>(
          context: context,
          barrierColor: Colors.black12,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, refresh) => Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 65, right: 12, left: 12),
                child: Material(
                  color: Colors.white,
                  elevation: 8,
                  borderRadius: BorderRadius.circular(16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 420,
                      maxHeight: 520,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          title: const Text(
                            'Notifikasi',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${_webAlerts.where((a) => !a.read).length} belum dibaca',
                            ),
                            TextButton(
                              onPressed: () {
                                _webSetState(() {
                                  for (final a in _webAlerts) {
                                    a.read = true;
                                  }
                                });
                                refresh(() {});
                              },
                              child: const Text('Tandai semua dibaca'),
                            ),
                          ],
                        ),
                        const Divider(),
                        if (_webAlerts.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'Belum ada peringatan baru selama sesi ini.',
                            ),
                          )
                        else
                          Flexible(
                            child: ListView(
                              shrinkWrap: true,
                              children: [
                                for (final a in _webAlerts)
                                  ListTile(
                                    tileColor: a.read
                                        ? Colors.white
                                        : const Color(0xFFFFF2EF),
                                    leading: Icon(
                                      a.reading.status.toLowerCase() == 'danger'
                                          ? Icons.local_fire_department
                                          : Icons.warning_amber_rounded,
                                      color:
                                          a.reading.status.toLowerCase() ==
                                              'danger'
                                          ? Colors.red.shade800
                                          : Colors.orange.shade800,
                                    ),
                                    title: Text(
                                      '${a.reading.status} — ${_webDeviceName(a.reading.deviceId)}',
                                    ),
                                    subtitle: Text(
                                      'Temperature: ${a.reading.dhtValid ? a.reading.temperature.toStringAsFixed(1) : "—"} °C • Smoke: ${a.reading.smoke.toStringAsFixed(0)}\n${_formatDateTime(a.reading.timestamp)}',
                                    ),
                                    trailing: a.read
                                        ? null
                                        : const Icon(
                                            Icons.circle,
                                            size: 9,
                                            color: Color(0xFF9E342F),
                                          ),
                                    onTap: () {
                                      _webSetState(() => a.read = true);
                                      refresh(() {});
                                    },
                                  ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _webCharts(List<Reading> readings, {bool compact = false}) {
    final ids = readings.map((r) => r.deviceId).toSet().toList()..sort();
    if (ids.isEmpty) return const Text('Belum ada data.');
    final selected = ids.contains(_webChartDevice)
        ? _webChartDevice
        : ids.first;
    final data = readings.where((r) => r.deviceId == selected).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final points = data.take(_webChartCount).toList().reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('Tren pembacaan sensor'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String>(
                value: selected,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Area',
                  border: OutlineInputBorder(),
                ),
                items: ids
                    .map(
                      (id) => DropdownMenuItem(
                        value: id,
                        child: Text(_webDeviceName(id)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) _webSetState(() => _webChartDevice = v);
                },
              ),
            ),
            for (final n in [10, 20])
              ChoiceChip(
                label: Text('$n data'),
                selected: _webChartCount == n,
                onSelected: (_) => _webSetState(() => _webChartCount = n),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _WebMetricChart(
          title: 'Temperature (°C)',
          color: const Color(0xFF9E342F),
          readings: points.where((r) => r.dhtValid).toList(),
          value: (r) => r.temperature,
          compact: compact,
        ),
        const SizedBox(height: 12),
        _WebMetricChart(
          title: 'Humidity (%)',
          color: const Color(0xFF287C91),
          readings: points.where((r) => r.dhtValid).toList(),
          value: (r) => r.humidity,
          compact: compact,
        ),
        const SizedBox(height: 12),
        _WebMetricChart(
          title: 'Smoke',
          color: const Color(0xFFB66A17),
          readings: points,
          value: (r) => r.smoke,
          compact: compact,
        ),
      ],
    );
  }
}

class _WebMetricChart extends StatelessWidget {
  const _WebMetricChart({
    required this.title,
    required this.color,
    required this.readings,
    required this.value,
    required this.compact,
  });
  final String title;
  final Color color;
  final List<Reading> readings;
  final double Function(Reading) value;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final values = readings.map(value).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE1DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
              if (values.isNotEmpty)
                Text(
                  'Min: ${values.reduce(math.min).toStringAsFixed(1)}   Max: ${values.reduce(math.max).toStringAsFixed(1)}   Average: ${(values.reduce((a, b) => a + b) / values.length).toStringAsFixed(1)}',
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: compact ? 125 : 210,
            child: values.length < 2
                ? const Center(child: Text('Belum cukup data untuk grafik.'))
                : CustomPaint(
                    painter: _WebTrendPainter(readings, values, color),
                  ),
          ),
          if (readings.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  _formatDateTime(readings.first.timestamp),
                  style: const TextStyle(fontSize: 10),
                ),
                Text(
                  _formatDateTime(readings.last.timestamp),
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            ),
          if (compact) ...[
            const SizedBox(height: 10),
            const Divider(),
            const Align(
              alignment: Alignment.centerRight,
              child: _WebLiveClock(),
            ),
          ],
        ],
      ),
    );
  }
}

class _WebTrendPainter extends CustomPainter {
  _WebTrendPainter(this.readings, this.values, this.color);
  final List<Reading> readings;
  final List<double> values;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 65 || size.height < 20 || values.length < 2) return;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final span = math.max(1.0, high - low);
    final minY = low - span * .1;
    final maxY = high + span * .1;
    final left = 44.0;
    final width = size.width - left - 8;
    final height = size.height - 42;
    for (int i = 0; i <= 4; i++) {
      final y = 20 + height * i / 4;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - 8, y),
        Paint()..color = const Color(0xFFECE4E2),
      );
      final label = TextPainter(
        text: TextSpan(
          text: (maxY - (maxY - minY) * i / 4).toStringAsFixed(1),
          style: const TextStyle(fontSize: 10, color: Colors.black54),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(0, y - 5));
    }
    final duration = math.max(
      1,
      readings.last.timestamp
          .difference(readings.first.timestamp)
          .inMilliseconds,
    );
    final path = Path();
    final dots = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x =
          left +
          width *
              readings[i].timestamp
                  .difference(readings.first.timestamp)
                  .inMilliseconds /
              duration;
      final y = 20 + height * (maxY - values[i]) / (maxY - minY);
      dots.add(Offset(x, y));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final fill = Path.from(path)
      ..lineTo(dots.last.dx, 20 + height)
      ..lineTo(dots.first.dx, 20 + height)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: .08));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    if (values.length <= 50) {
      for (final dot in dots) {
        canvas.drawCircle(dot, 2.5, Paint()..color = color);
      }
    }
    if (low != high) {
      for (final entry in [
        (values.indexOf(high), 'Max', Colors.red.shade800),
        (values.indexOf(low), 'Min', Colors.green.shade800),
      ]) {
        final dot = dots[entry.$1];
        canvas.drawCircle(dot, 4, Paint()..color = entry.$3);
        final label = TextPainter(
          text: TextSpan(
            text: '${entry.$2}: ${values[entry.$1].toStringAsFixed(1)}',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: entry.$3,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(
          canvas,
          Offset(
            (dot.dx - label.width / 2)
                .clamp(0.0, math.max(0.0, size.width - label.width))
                .toDouble(),
            (dot.dy + (entry.$2 == 'Max' ? -15 : 5))
                .clamp(0.0, math.max(0.0, size.height - label.height))
                .toDouble(),
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WebTrendPainter old) => true;
}

class _WebProfile extends StatelessWidget {
  const _WebProfile();
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Text('Silakan masuk kembali.');
    final ref = FirebaseFirestore.instance
        .collection('user_profiles')
        .doc(user.uid);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: ref.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Text('Profil tidak dapat dibaca. Periksa izin akses.');
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final data = snapshot.data!.data();
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CircleAvatar(
                      radius: 32,
                      backgroundColor: Color(0xFFFFE7E3),
                      child: Icon(
                        Icons.person,
                        size: 36,
                        color: Color(0xFF9E342F),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      data?['name']?.toString() ??
                          user.displayName ??
                          user.email ??
                          'Pengguna',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(height: 32),
                    ListTile(
                      leading: const Icon(Icons.badge_outlined),
                      title: const Text('Nama lengkap'),
                      subtitle: Text(
                        data?['name']?.toString() ??
                            user.displayName ??
                            'Belum dilengkapi',
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.email_outlined),
                      title: const Text('Email akun'),
                      subtitle: Text(user.email ?? '—'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.phone_outlined),
                      title: const Text('Nomor telepon'),
                      subtitle: Text(data?['phone']?.toString() ?? '—'),
                    ),

                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          icon: const Icon(Icons.edit),
                          label: Text(
                            data == null ? 'Buat profil' : 'Edit profil',
                          ),
                          onPressed: () => _edit(context, ref, data),
                        ),
                        if (data != null)
                          OutlinedButton.icon(
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Hapus data profil'),
                            onPressed: () async {
                              final yes = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Hapus data profil?'),
                                  content: const Text(
                                    'Akun masuk tetap tersedia.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Batal'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Hapus'),
                                    ),
                                  ],
                                ),
                              );
                              if (yes == true) {
                                try {
                                  await ref.delete();
                                } catch (e) {
                                  if (context.mounted)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Gagal menghapus profil.',
                                        ),
                                      ),
                                    );
                                }
                              }
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _edit(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, dynamic>? data,
  ) async {
    final name = TextEditingController(
      text:
          data?['name']?.toString() ??
          FirebaseAuth.instance.currentUser?.displayName ??
          '',
    );
    final phone = TextEditingController(text: data?['phone']?.toString() ?? '');

    final key = GlobalKey<FormState>();
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(data == null ? 'Buat profil' : 'Edit profil'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Nama lengkap',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nama wajib diisi'
                        : null,
                  ),
                  TextFormField(
                    controller: phone,
                    maxLength: 30,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor telepon',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    final payload = {
      'name': name.text.trim(),
      'phone': phone.text.trim(),
      'nickname': data?['nickname']?.toString() ?? '',
    };
    if (save == true) {
      try {
        await ref.set(payload);
      } catch (e) {
        if (context.mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal menyimpan profil.')),
          );
      }
    }
    name.dispose();
    phone.dispose();
  }
}

class _WebLiveClock extends StatefulWidget {
  const _WebLiveClock();

  @override
  State<_WebLiveClock> createState() => _WebLiveClockState();
}

class _WebLiveClockState extends State<_WebLiveClock> {
  late final Stream<DateTime> _clock = Stream<DateTime>.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DateTime>(
      stream: _clock,
      initialData: DateTime.now(),
      builder: (context, snapshot) {
        return Text(
          'Waktu saat ini: ${_formatDateTime(snapshot.data ?? DateTime.now())}',
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        );
      },
    );
  }
}

class _WebFreshnessBuilder extends StatefulWidget {
  const _WebFreshnessBuilder({required this.builder});
  final Widget Function(DateTime) builder;
  @override
  State<_WebFreshnessBuilder> createState() => _WebFreshnessBuilderState();
}

class _WebFreshnessBuilderState extends State<_WebFreshnessBuilder> {
  late final Stream<DateTime> _clock = Stream<DateTime>.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  );
  @override
  Widget build(BuildContext context) => StreamBuilder<DateTime>(
    stream: _clock,
    initialData: DateTime.now(),
    builder: (context, snapshot) => widget.builder(DateTime.now()),
  );
}

// Identitas akun dari Firebase Authentication untuk sidebar web.
class _WebCurrentUserCard extends StatelessWidget {
  const _WebCurrentUserCard();

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? 'Pengguna';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: Colors.white.withValues(alpha: 0.20),
            child: const Icon(
              Icons.person_outline,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tooltip(
                  message: email,
                  child: Text(
                    email,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Peran: Pengguna',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
