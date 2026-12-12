part of 'dashboard_screen.dart';

extension _DashboardWebUi on _DashboardScreenState {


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
    required ValueChanged<int> onHistoryCountChanged,
    required bool reportLoading,
    required List<Reading> trend,
    required Reading latest,
    required List<String> historyDeviceIds,
    required String selectedHistoryDevice,
  }) {
    return Row(
      children: [
        Container(
          width: 205,
          color: const Color(0xFF9E342F),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 22, 12, 30),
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
                _sideItem(
                  Icons.dashboard,
                  'Dashboard',
                  _desktopTab == 0,
                  () => _webSetState(() => _desktopTab = 0),
                ),
                _sideItem(
                  Icons.list_alt,
                  'Riwayat Sensor',
                  _desktopTab == 1,
                  () {
                    _webSetState(() => _desktopTab = 1);
                    onResetHistory();
                  },
                ),
                _sideItem(
                  Icons.show_chart,
                  'Grafik',
                  _desktopTab == 2,
                  () => _webSetState(() => _desktopTab = 2),
                ),
                _sideItem(
                  Icons.assessment,
                  'Laporan',
                  _desktopTab == 5,
                  () {
                    _webSetState(() => _desktopTab = 5);
                    _loadReportData();
                  },
                ),
                _sideItem(
                  Icons.settings,
                  'Pengaturan',
                  _desktopTab == 3,
                  () => _webSetState(() => _desktopTab = 3),
                ),
                _sideItem(
                  Icons.info,
                  'Tentang',
                  _desktopTab == 4,
                  () => _webSetState(() => _desktopTab = 4),
                ),

                const SizedBox(height: 12),

                _sideItem(Icons.logout, 'Logout', false, () async {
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
                }),
              ],
            ),
          ),
        ),
        Expanded(
          child: SafeArea(
            child: Column(
              children: [
                if (_desktopTab != 5)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _desktopTab == 1
                                  ? 'Riwayat Sensor'
                                  : _desktopTab == 2
                                  ? 'Grafik Sensor'
                                  : _desktopTab == 3
                                  ? 'Pengaturan Sistem'
                                  : _desktopTab == 4
                                  ? 'Tentang Fire Smart Alarm'
                                  : 'Dashboard Monitoring',
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _desktopTab == 1
                                  ? 'Lihat riwayat pembacaan sensor.'
                                  : _desktopTab == 2
                                  ? 'Pantau perubahan suhu, kelembapan, dan asap.'
                                  : _desktopTab == 3
                                  ? 'Kelola alarm dan lihat aturan kondisi sensor.'
                                  : 'Pantau kondisi laboratorium secara real-time',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.circle,
                        color: Colors.red,
                        size: 10,
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        'Real-time',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                      const SizedBox(width: 22),
                      Text(
                        _formatDateTime(DateTime.now()),
                        style: const TextStyle(fontSize: 12),
                      ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.fromLTRB(22, 18, 22, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Laporan Monitoring Sensor',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Ringkasan dan riwayat pembacaan sensor berdasarkan periode dan status.',
                          style: TextStyle(color: Colors.black54, fontSize: 13),
                        ),
                        SizedBox(height: 16),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
                    children: [
                if (_desktopTab == 0) ...[
                  _buildLatestReadingsSection(deviceReadings),
                  const SizedBox(height: 14),
                  const _AlarmControlCard(),
                  const SizedBox(height: 16),
                  _sectionTitle('Grafik 20 data terakhir'),
                  const SizedBox(height: 10),
                  _buildChartCard(trend, height: 118),
                  const SizedBox(height: 18),
                  _sectionTitle('Riwayat Sensor Terbaru'),
                  const SizedBox(height: 8),
                  _desktopHistoryTable(readings.take(5).toList()),
                ] else if (_desktopTab == 1) ...[
                  _sectionTitle('Pilih perangkat'),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 280,
                    child: DropdownButtonFormField<String>(
                      value: selectedHistoryDevice,
                      isExpanded: true,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF352725)),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        filled: true,
                        fillColor: const Color(0xFFFFFBFA),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF9E5148))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF9E5148))),
                      ),
                      items: [
                        const DropdownMenuItem(value: 'Semua perangkat', child: Text('Semua perangkat', style: TextStyle(fontSize: 12))),
                        ...historyDeviceIds.map((id) => DropdownMenuItem(value: id, child: Text(id, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                      ],
                      onChanged: (value) {
                        if (value != null) onHistoryDeviceChanged(value);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  _sectionTitle('Pilih jumlah data'),
                  const SizedBox(height: 10),
                  Row(
                    children: [20, 50, 100]
                        .map(
                          (dataCount) => Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: dataCount == 100 ? 0 : 10,
                              ),
                              child: ChoiceChip(
                                label: Center(child: Text('$dataCount')),
                                selected: _desktopHistoryCount == dataCount,
                                showCheckmark: false,
                                selectedColor: _accent,
                                backgroundColor: _cardColor,
                                labelStyle: TextStyle(
                                  color: _desktopHistoryCount == dataCount
                                      ? Colors.white
                                      : Colors.black87,
                                  fontWeight: FontWeight.bold,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide.none,
                                ),
                                onSelected: (_) => onHistoryCountChanged(dataCount),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  _buildChartCard(
                    historyDeviceReadings.reversed.toList(),
                    height: 220,
                  ),
                  const SizedBox(height: 18),
                  _sectionTitle(
                    'Daftar Riwayat Sensor (${historyDeviceReadings.length} data terbaru)',
                  ),
                  const SizedBox(height: 8),
                  _desktopHistoryTable(historyDeviceReadings),
                  if (historyLoading)
                    const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: _accent))),
                  if (historyHasMore && !historyLoading)
                    Center(child: TextButton(onPressed: onLoadMoreHistory, child: const Text('Muat lebih banyak'))),
                ] else if (_desktopTab == 2) ...[
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _sectionTitle('Tren 20 data sensor terakhir'),
                          const SizedBox(height: 10),
                          _buildChartCard(trend, height: 280),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _buildSensorCard(
                                  icon: Icons.thermostat,
                                  title: 'Suhu terbaru',
                                  value:
                                      '${latest.temperature.toStringAsFixed(1)} °C',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildSensorCard(
                                  icon: Icons.water_drop,
                                  title: 'Kelembapan terbaru',
                                  value:
                                      '${latest.humidity.toStringAsFixed(1)} %',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: _buildMq2Card(latest)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else if (_desktopTab == 3) ...[
                  const _AlarmControlCard(),
                  const SizedBox(height: 16),
                  const SizedBox(height: 16),
                  const _ThresholdSettingsCard(),
                ] else if (_desktopTab == 4) ...[
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFEDE1DF),
                          ),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.local_fire_department,
                              color: Color(0xFFF44336),
                              size: 34,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Fire Smart Alarm',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Sistem pemantauan kondisi laboratorium menggunakan sensor suhu, kelembapan, dan asap. Data ditampilkan secara real-time untuk membantu pengguna memantau kondisi ruangan.',
                              style: TextStyle(fontSize: 13),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Komponen: ESP32, DHT22, MQ-2, buzzer, LED, dan Firebase Firestore.',
                              style: TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ] else if (_desktopTab == 5) ...[
                  if (reportLoading)
                    const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: _accent)))
                  else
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
    );
  }

}