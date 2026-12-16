part of 'dashboard_screen.dart';

extension _DashboardMobileUi on _DashboardScreenState {
  String _mobileDeviceName(String id) {
    if (id == 'ESP32_001') return 'Area Depan';
    if (id == 'ESP32_002') return 'Area Belakang';
    return id;
  }

  Color _mobileStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'danger': return const Color(0xFFD93636);
      case 'warning': return const Color(0xFFE6A21A);
      default: return const Color(0xFF3B9B70);
    }
  }

  Widget _mobilePill(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF7D2929) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? const Color(0xFF7D2929) : const Color(0xFFE7D9D0)),
        ),
        child: Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600,
          color: selected ? Colors.white : const Color(0xFF655A55))),
      ),
    );
  }

  Widget _mobileFeatureHeader(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Material(
            color: const Color(0xFFFCE4E6),
            borderRadius: BorderRadius.circular(12),
            child: IconButton(
              tooltip: 'Kembali ke Beranda',
              onPressed: () => _mobileSetState(() => _mobileTab = 0),
              icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF8B3A35)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF35211E))),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 10, color: Color(0xFF887A73))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHomeScreen(List<Reading> deviceReadings) {
    final ids = deviceReadings
        .map((r) => r.deviceId.trim().isEmpty ? 'Perangkat tanpa ID' : r.deviceId.trim())
        .toSet()
        .toList()
      ..sort();
    final selectedId = ids.contains(_mobileHomeDevice)
        ? _mobileHomeDevice
        : (ids.isNotEmpty ? ids.first : '');
    final visible = deviceReadings.where((r) =>
        (r.deviceId.trim().isEmpty ? 'Perangkat tanpa ID' : r.deviceId.trim()) == selectedId).toList();
    final latest = visible.isNotEmpty ? visible.first : deviceReadings.first;
    final status = latest.status.toLowerCase();
    final color = _mobileStatusColor(status);
    final label = status == 'danger' ? 'DANGER' : status == 'warning' ? 'WARNING' : 'NORMAL';
    final landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final width = MediaQuery.sizeOf(context).width;
    final hubSize = landscape ? 218.0 : (width < 370 ? 226.0 : 250.0);

    Widget sensorCard({
      required IconData icon,
      required String title,
      required String value,
      required String subtitle,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0EE),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFFE8D8D3)),
            ),
            child: Column(
              children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(icon, size: 13, color: const Color(0xFF9E4742)),
                  const SizedBox(width: 3),
                  Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF392522)))),
                ]),
                const SizedBox(height: 5),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF261C1B))),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: color)),
              ],
            ),
          ),
        ),
      );
    }

    final hub = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: const Color(0xFFE8D8D3)),
        boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: SizedBox(
        width: double.infinity,
        height: hubSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _mobilePulseController,
              builder: (context, child) {
                final t = _mobilePulseController.value;
                final scale = .78 + (.20 * t);
                return Container(
                  width: hubSize * scale,
                  height: hubSize * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color.withOpacity((1 - t) * .55),
                      width: 2,
                    ),
                  ),
                );
              },
            ),
            Container(
              width: hubSize * .91,
              height: hubSize * .91,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color.withOpacity(.22), width: 1.2),
              ),
            ),
            Container(
              width: hubSize * .78,
              height: hubSize * .78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color.withOpacity(.55), width: 2),
                boxShadow: [
                  BoxShadow(color: color.withOpacity(.17), blurRadius: 17, spreadRadius: 4),
                  BoxShadow(color: color.withOpacity(.10), blurRadius: 30, spreadRadius: 8),
                ],
              ),
            ),
            Container(
              width: hubSize * .68,
              height: hubSize * .68,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFF5F5), Color(0xFFFCE4E6)],
                ),
                border: Border.all(color: color, width: 3.2),
                boxShadow: [BoxShadow(color: color.withOpacity(.22), blurRadius: 22, spreadRadius: 1)],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (status == 'danger')
                    AnimatedBuilder(
                      animation: _mobilePulseController,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(0, -12 * Curves.easeInOut.transform(_mobilePulseController.value)),
                        child: child,
                      ),
                      child: Icon(Icons.local_fire_department_rounded, color: color, size: 25),
                    )
                  else
                    Icon(
                      status == 'warning' ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
                      color: color, size: 25,
                    ),
                  const SizedBox(height: 4),
                  const Text('STATUS SISTEM', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .8, color: Color(0xFF685856))),
                  const SizedBox(height: 2),
                  FittedBox(child: Text(label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color))),
                  // Nilai asap tidak ditampilkan di dalam lingkaran status sistem.
                  const SizedBox.shrink(),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE8D8D3))),
                    child: Text(_mobileDeviceName(selectedId), maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 7, fontWeight: FontWeight.w800, color: Color(0xFF8B3A35))),
                  ),
                ],
              ),
            ),
            Positioned(top: 2, left: 2, child: _mobileSensorBubble(Icons.thermostat_rounded, 'Temp', () => _showMobileMetricDetail(latest, 'Suhu', Icons.thermostat_rounded))),
            Positioned(top: 2, right: 2, child: _mobileSensorBubble(Icons.water_drop_rounded, 'Humid', () => _showMobileMetricDetail(latest, 'Kelembapan', Icons.water_drop_rounded))),
            Positioned(bottom: 2, left: 2, child: _mobileSensorBubble(Icons.cloud_rounded, 'Smoke', () => _showMobileMetricDetail(latest, 'Asap', Icons.cloud_rounded))),
            Positioned(bottom: 2, right: 2, child: _mobileSensorBubble(Icons.memory_rounded, 'Node', () => _showMobileMetricDetail(latest, 'Perangkat', Icons.memory_rounded))),
          ],
        ),
      ),
    );

    final sensorSummary = Row(
      children: [
        sensorCard(icon: Icons.thermostat_rounded, title: 'Temperature',
          value: '${latest.temperature.toStringAsFixed(1)}°C',
          subtitle: status == 'danger' ? 'Tinggi!' : status == 'warning' ? 'Meningkat' : 'Stabil',
          onTap: () => _showMobileMetricDetail(latest, 'Suhu', Icons.thermostat_rounded)),
        const SizedBox(width: 7),
        sensorCard(icon: Icons.water_drop_rounded, title: 'Humidity',
          value: '${latest.humidity.toStringAsFixed(0)}%',
          subtitle: status == 'danger' ? 'Kering' : status == 'warning' ? 'Menurun' : 'Ideal',
          onTap: () => _showMobileMetricDetail(latest, 'Kelembapan', Icons.water_drop_rounded)),
        const SizedBox(width: 7),
        sensorCard(icon: Icons.cloud_rounded, title: 'Smoke',
          value: '${latest.smoke.toStringAsFixed(0)} ppm',
          subtitle: status == 'danger' ? 'Bahaya!' : status == 'warning' ? 'Waspada' : 'Bersih',
          onTap: () => _showMobileMetricDetail(latest, 'Asap', Icons.cloud_rounded)),
      ],
    );

    final deviceStatusAlert = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: const Color(0xFFE8D8D3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Perangkat & Status Koneksi',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF392522)),
                    ),
                  ),
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('alarm-control')
                        .doc(selectedId == 'ESP32_001'
                            ? 'esp32-lab-01'
                            : 'esp32-lab-02')
                        .snapshots(),
                    builder: (context, snapshot) {
                      final data = snapshot.data?.data() ?? <String, dynamic>{};
                      final lastSeen = data['lastSeen'];
                      final lastSeenDate = lastSeen is Timestamp
                          ? lastSeen.toDate()
                          : null;

                      return StreamBuilder<int>(
                        stream: Stream.periodic(const Duration(seconds: 1), (tick) => tick),
                        builder: (context, tickSnapshot) {
                          final online = lastSeenDate != null &&
                              DateTime.now().difference(lastSeenDate).inSeconds <= 30 &&
                              !DateTime.now().isBefore(lastSeenDate);
                          final statusText = snapshot.hasError
                              ? 'Error'
                              : lastSeenDate == null
                                  ? 'Belum tersedia'
                                  : online
                                      ? 'Online'
                                      : 'Offline';
                          final statusColor = snapshot.hasError
                              ? Colors.red
                              : online
                                  ? const Color(0xFF008744)
                                  : Colors.orange;
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: online ? const Color(0xFF00D875) : statusColor,
                                  shape: BoxShape.circle,
                                  boxShadow: online
                                      ? const [BoxShadow(color: Color(0x6600D875), blurRadius: 6, spreadRadius: 1)]
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(statusText, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: statusColor)),
                              const SizedBox(width: 8),
                              Text(
                                '• ${lastSeenDate == null ? '--/--/----' : _formatDateTime(lastSeenDate).split(' ').first}',
                                style: const TextStyle(fontSize: 9, color: Color(0xFF887A73)),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 9),
              if (ids.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF6F3),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: const Color(0xFFE8D8D3)),
                  ),
                  child: Row(
                    children: ids.map((id) {
                      final selected = selectedId == id;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Material(
                            color: selected ? const Color(0xFFA44944) : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _mobileSetState(() => _mobileHomeDevice = id),
                              child: SizedBox(
                                height: 36,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(_mobileDeviceName(id), maxLines: 1, overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                                          color: selected ? Colors.white : const Color(0xFF392522))),
                                    ),
                                    const SizedBox(width: 5),
                                    Container(
                                      width: 12,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: selected ? Colors.white70 : const Color(0xFFC9C5C2),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: status == 'danger' ? const Color(0xFFFCE8EB) : status == 'warning' ? const Color(0xFFFFF5E4) : const Color(0xFFE8F8F0),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withOpacity(.35)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (status == 'danger')
              AnimatedBuilder(
                animation: _mobilePulseController,
                builder: (context, child) => Opacity(
                  opacity: 0.35 + (0.65 * math.sin(_mobilePulseController.value * math.pi)),
                  child: child,
                ),
                child: Icon(Icons.error_rounded, color: color, size: 16),
              )
            else
              Icon(status == 'warning' ? Icons.warning_rounded : Icons.check_circle_rounded, color: color, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(
              status == 'danger'
                ? 'BAHAYA KEBAKARAN TERDETEKSI! Segera lakukan pemeriksaan dan ikuti prosedur evakuasi.'
                : status == 'warning'
                  ? 'Peringatan dini. Periksa kondisi laboratorium dan perubahan pembacaan sensor.'
                  : 'Kondisi laboratorium komputer aman. Seluruh pembacaan sensor dalam kondisi normal.',
              style: const TextStyle(fontSize: 10, height: 1.4, color: Color(0xFF392522)),
            )),
          ]),
        ),
        const SizedBox(height: 9),
      ],
    );

    final alarmControl = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE8D8D3)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kontrol Alarm', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF392522))),
          SizedBox(height: 7),
          _AlarmControlCard(friendlyNames: true),
          SizedBox(height: 5),
          Text('Kontrol buzzer tidak menonaktifkan pemantauan sensor kebakaran.',
            style: TextStyle(fontSize: 9, color: Color(0xFF887A73))),
        ],
      ),
    );

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: landscape ? 900 : 560),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(landscape ? 18 : 14, 8, landscape ? 18 : 14, 0),
                child: Row(children: [
                  Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFFCE4E6), borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFFE8D8D3))),
                    child: const Icon(Icons.local_fire_department_rounded, color: Color(0xFF8B3A35), size: 22)),
                  const SizedBox(width: 10),
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Fire Smart Alarm', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF261C1B))),
                    Text('Laboratorium Komputer • Firebase Live', style: TextStyle(fontSize: 9, color: Color(0xFF685856))),
                  ])),
                  IconButton(onPressed: () => _mobileSetState(() => _mobileTab = 1), tooltip: 'Notifikasi',
                    icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF8B3A35))),
                ]),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(landscape ? 18 : 14, 9, landscape ? 18 : 14, 20),
                  children: [
              if (landscape)
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(child: hub),
                        const SizedBox(height: 9),
                        sensorSummary,
                        const SizedBox(height: 9),
                        deviceStatusAlert,
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 6,
                    child: alarmControl,
                  ),
                ])
              else ...[
                Center(child: hub),
                const SizedBox(height: 10),
                sensorSummary,
                const SizedBox(height: 10),
                deviceStatusAlert,
                const SizedBox(height: 9),
                alarmControl,
              ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileSensorBubble(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: const Color(0xFFFCE4E6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFE8D8D3)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: SizedBox(
          width: 47,
          height: 47,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: const Color(0xFF8B3A35)),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Color(0xFF8B3A35))),
            ],
          ),
        ),
      ),
    );
  }

  void _showMobileMetricDetail(Reading reading, String metric, IconData icon) {
    final isTemperature = metric == 'Suhu';
    final isHumidity = metric == 'Kelembapan';
    final isDevice = metric == 'Perangkat';
    final value = isTemperature
        ? '${reading.temperature.toStringAsFixed(1)} °C'
        : isHumidity
            ? '${reading.humidity.toStringAsFixed(0)} %'
            : isDevice
                ? _mobileDeviceName(reading.deviceId)
                : '${reading.smoke.toStringAsFixed(0)} ppm';
    final detailTitle = isTemperature
        ? 'Suhu'
        : isHumidity
            ? 'Kelembapan'
            : isDevice
                ? 'Perangkat'
                : 'Asap';
    final description = isTemperature
        ? 'Detail suhu ruangan saat ini.'
        : isHumidity
            ? 'Detail kelembapan udara saat ini.'
            : isDevice
                ? 'Detail perangkat yang sedang aktif.'
                : 'Detail kondisi asap di ruangan.';

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE8D8D3)),
            boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF9E4742),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Kembali', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                  const Spacer(),
                  const Text('Detail', style: TextStyle(fontSize: 12, color: Color(0xFF887A73), fontWeight: FontWeight.w600)),
                ],
              ),
              const Divider(color: Color(0xFFE8D8D3), height: 18),
              Row(
                children: [
                  Icon(icon, color: const Color(0xFF8B3A35), size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Detail $detailTitle • ${_mobileDeviceName(reading.deviceId)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF392522))),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F6),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFE8D8D3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(isTemperature ? 'Suhu Saat Ini' : isHumidity ? 'Kelembapan Relatif' : isDevice ? 'Perangkat Aktif' : 'Konsentrasi Asap',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF887A73)))),
                    const SizedBox(width: 8),
                    Flexible(child: Text(value, textAlign: TextAlign.end,
                      style: TextStyle(fontSize: isDevice ? 17 : 23, fontWeight: FontWeight.w900, color: Color(0xFF0879B8)))),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Text(description, style: const TextStyle(fontSize: 11, color: Color(0xFF685856), height: 1.4)),
              const SizedBox(height: 8),
              _mobileInfoLine('Status sistem', _statusLabel(reading.status.toUpperCase())),
              _mobileInfoLine('Waktu pembacaan', _formatDateTime(reading.timestamp)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileDeviceSelector(List<String> ids, String selected, ValueChanged<String> onChanged) {
    final options = ['Semua perangkat', ...ids];
    return Wrap(
      spacing: 6,
      runSpacing: 7,
      children: options.map((id) {
        final label = id == 'Semua perangkat' ? 'Semua Area' : _mobileDeviceName(id);
        final selectedNow = selected == id;
        final color = const Color(0xFFA44944);
        return InkWell(
          onTap: () => onChanged(id),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            constraints: const BoxConstraints(minHeight: 32),
            decoration: BoxDecoration(
              color: selectedNow ? color.withOpacity(.08) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(selectedNow ? .75 : .4)),
            ),
            child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ),
        );
      }).toList(),
    );
  }

  Widget _mobileHistoryStatusPill(String label, bool selected, VoidCallback onTap) {
    final color = label == 'Normal'
        ? const Color(0xFF00A85A)
        : label == 'Warning'
            ? const Color(0xFFFF8A00)
            : label == 'Danger'
                ? const Color(0xFFFF1744)
                : const Color(0xFFA44944);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        constraints: const BoxConstraints(minHeight: 32),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(.08) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(selected ? .75 : .4)),
        ),
        child: Text(label == 'Semua' ? 'Semua Status' : label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      ),
    );
  }

  void _showMobileReadingDetail(Reading reading) {
    final color = _mobileStatusColor(reading.status);
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE8D8D3)),
            boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                TextButton.icon(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF9E4742),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Kembali', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
                const Spacer(),
                const Text('Detail Pembacaan', style: TextStyle(fontSize: 12, color: Color(0xFF887A73), fontWeight: FontWeight.w600)),
              ]),
              const Divider(color: Color(0xFFE8D8D3), height: 18),
              Text(_mobileDeviceName(reading.deviceId), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF392522))),
              const SizedBox(height: 4),
              Text(_statusLabel(reading.status.toUpperCase()), style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w700)),
              const SizedBox(height: 13),
              Row(children: [
                _mobileDetailMetric('${reading.temperature.toStringAsFixed(1)}°C', 'Suhu'),
                const SizedBox(width: 8),
                _mobileDetailMetric('${reading.humidity.toStringAsFixed(0)}%', 'Kelembapan'),
                const SizedBox(width: 8),
                _mobileDetailMetric(reading.smoke.toStringAsFixed(0), 'Asap'),
              ]),
              const SizedBox(height: 12),
              _mobileInfoLine('Waktu pembacaan', _formatDateTime(reading.timestamp)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileDetailMetric(String value, String label) => Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
    decoration: BoxDecoration(color: const Color(0xFFFBF3EB), borderRadius: BorderRadius.circular(12)),
    child: Column(children: [Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF392522))),
      const SizedBox(height: 3), Text(label, style: const TextStyle(fontSize: 9, color: Color(0xFF887A73)))])));

  Widget _mobileInfoLine(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF887A73)),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  Widget _buildMobileHistoryScreen(List<Reading> readings) {
    const ids = ['ESP32_001', 'ESP32_002'];
    final selectedDevice = _selectedHistoryDevice == 'Semua perangkat' || ids.contains(_selectedHistoryDevice) ? _selectedHistoryDevice : 'Semua perangkat';
    String deviceIdOf(Reading reading) =>
        reading.deviceId.trim().isEmpty ? 'Perangkat tanpa ID' : reading.deviceId.trim();
    final filtered = readings.where((r) {
      final device = selectedDevice == 'Semua perangkat' || deviceIdOf(r) == selectedDevice;
      final status = _mobileHistoryStatus == 'Semua' || r.status.toLowerCase() == _mobileHistoryStatus.toLowerCase();
      return device && status;
    }).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return SafeArea(child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        child: _mobileFeatureHeader('Riwayat Pembacaan Sensor', 'Detail dan riwayat data sensor secara real-time'),
      ),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(14, 0, 14, 20), children: [
      _mobileDeviceSelector(ids, selectedDevice, (v) {
        _mobileSetState(() {
          _selectedHistoryDevice = v;
          _desktopHistoryCount = 20;
        });
        _loadHistoryPage(reset: true);
      }),
      const SizedBox(height: 10),
      Wrap(
         spacing: 6,
         runSpacing: 7,
         children: ['Semua', 'Normal', 'Warning', 'Danger'].map((s) =>
           _mobileHistoryStatusPill(s, _mobileHistoryStatus == s,
             () => _mobileSetState(() => _mobileHistoryStatus = s))).toList(),
       ),
      const SizedBox(height: 13),
      if (filtered.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(30), child: Text('Belum ada data untuk filter ini.', style: TextStyle(color: Color(0xFF887A73)))))
      else ...filtered.take(_desktopHistoryCount).toList().asMap().entries.map((entry) {
        final r = entry.value; final c = _mobileStatusColor(r.status);
        return InkWell(
          key: ValueKey('${r.deviceId}_${r.timestamp.microsecondsSinceEpoch}'),
          onTap: () => _showMobileReadingDetail(r),
          borderRadius: BorderRadius.circular(13),
          child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFFEDE3DC))),
            child: Row(children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
              const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text('${_formatTime(r.timestamp)} · ${_mobileDeviceName(r.deviceId)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Color(0xFF887A73)))),
                  Text(_statusLabel(r.status.toUpperCase()), style: TextStyle(fontSize: 9, color: c, fontWeight: FontWeight.w700))]),
                const SizedBox(height: 5),
                Text('${r.temperature.toStringAsFixed(1)}°C   ${r.humidity.toStringAsFixed(0)}%   MQ-2 ${r.smoke.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF392522))),
              ])),
              const SizedBox(width: 5), const Icon(Icons.chevron_right, size: 17, color: Color(0xFF9A8C84)),
            ])),
        );
      }),
      if (_historyError != null)
        Padding(padding: const EdgeInsets.all(12), child: Text('Riwayat gagal dimuat: $_historyError')),
      if (_historyLoading)
        const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: _accent))),
      if (_historyHasMore && !_historyLoading)
        TextButton(onPressed: () {
          _mobileSetState(() => _desktopHistoryCount += 20);
          _loadHistoryPage();
        }, child: const Text('Muat lebih banyak')),
    ])),
    ]));
  }

  Widget _buildMobileReportScreen(List<Reading> readings) {
    final now = DateTime.now();
    final duration = _mobileReportPeriod == '1 jam'
        ? const Duration(hours: 1)
        : _mobileReportPeriod == '7 hari'
            ? const Duration(days: 7)
            : const Duration(hours: 24);
    final range = _reportDateRange;
    final filtered = readings.where((r) {
      final dateMatches = range != null
          ? !r.timestamp.isBefore(DateTime(range.start.year, range.start.month, range.start.day)) &&
              r.timestamp.isBefore(DateTime(range.end.year, range.end.month, range.end.day + 1))
          : !r.timestamp.isBefore(now.subtract(duration));
      final statusMatches = _reportStatus == 'Semua' ||
          r.status.toLowerCase() == _reportStatus.toLowerCase();
      return dateMatches && statusMatches;
    }).toList();

    final normal = filtered.where((r) => r.status.toLowerCase() == 'normal').length;
    final warning = filtered.where((r) => r.status.toLowerCase() == 'warning').length;
    final danger = filtered.where((r) => r.status.toLowerCase() == 'danger').length;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: _mobileFeatureHeader('Laporan & Analisis Sensor', 'Ringkasan dan grafik pembacaan sensor'),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
              children: [
          if (_reportLoading) const LinearProgressIndicator(color: _accent),
          if (_reportError != null) Text('Laporan gagal dimuat: $_reportError'),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: ['1 jam', '24 jam', '7 hari']
                .map((period) => _mobilePill(
                      period,
                      _reportDateRange == null && _mobileReportPeriod == period,
                      () {
                        _mobileSetState(() {
                          _mobileReportPeriod = period;
                          _reportDateRange = null;
                        });
                        _loadReportData();
                      },
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEDE3DC)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Filter laporan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF35211E))),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickReportDateRange,
                      icon: const Icon(Icons.calendar_month_rounded, size: 16),
                      label: Text(
                        _reportDateRange == null
                            ? 'Pilih tanggal'
                            : '${_dateOnly(_reportDateRange!.start)} – ${_dateOnly(_reportDateRange!.end)}',
                        style: const TextStyle(fontSize: 10),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _accent,
                        side: const BorderSide(color: Color(0xFFE3C9C4)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: filtered.isEmpty ? null : () => _showPdfExportOptions(filtered),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                      label: const Text('Ekspor PDF', style: TextStyle(fontSize: 10)),
                      style: FilledButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: filtered.isEmpty ? null : () => _showCsvExportOptions(filtered),
                      icon: const Icon(Icons.table_view_rounded, size: 16),
                      label: const Text('Ekspor Excel', style: TextStyle(fontSize: 10)),
                      style: FilledButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _reportStatus,
                        style: const TextStyle(fontSize: 14, color: Color(0xFF352725)),
                        isExpanded: true,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Status sensor',
                          labelStyle: const TextStyle(fontSize: 14, color: _accent),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Semua', child: Text('Semua status', style: TextStyle(fontSize: 14))),
                          DropdownMenuItem(value: 'Normal', child: Text('Normal', style: TextStyle(fontSize: 14))),
                          DropdownMenuItem(value: 'Warning', child: Text('Warning', style: TextStyle(fontSize: 14))),
                          DropdownMenuItem(value: 'Danger', child: Text('Danger', style: TextStyle(fontSize: 14))),
                        ],
                        onChanged: (value) {
                          if (value != null) _mobileSetState(() => _reportStatus = value);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        _mobileSetState(() {
                          _reportDateRange = null;
                          _reportStatus = 'Semua';
                          _mobileReportPeriod = '24 jam';
                          _reportVisibleCount = 40;
                        });
                        _loadReportData();
                      },
                      icon: const Icon(Icons.restart_alt_rounded, size: 16),
                      label: const Text('Reset', style: TextStyle(fontSize: 10)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF675A57),
                        side: const BorderSide(color: Color(0xFFE8DEDC)),
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            _mobileSummary(normal, 'Normal', const Color(0xFF3B9B70)),
            const SizedBox(width: 7),
            _mobileSummary(warning, 'Warning', const Color(0xFFE6A21A)),
            const SizedBox(width: 7),
            _mobileSummary(danger, 'Danger', const Color(0xFFD93636)),
          ]),
          const SizedBox(height: 12),
          _mobileReportChart('Suhu (°C)', filtered.map((r) => r.temperature).toList(), const Color(0xFFC83F45)),
          const SizedBox(height: 9),
          _mobileReportChart('Kelembapan (%)', filtered.map((r) => r.humidity).toList(), const Color(0xFF579AC6)),
          const SizedBox(height: 9),
          _mobileReportChart('Gas MQ-2', filtered.map((r) => r.smoke).toList(), const Color(0xFFE0A72E)),
          const SizedBox(height: 10),
          Text(
            '${filtered.length} pembacaan sesuai filter yang dipilih.',
            style: const TextStyle(fontSize: 10, color: Color(0xFF887A73)),
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileSummary(int count, String label, Color color) => Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(color: color.withValues(alpha: .12), border: Border.all(color: color.withValues(alpha: .3)), borderRadius: BorderRadius.circular(12)),
    child: Column(children: [Text('$count', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)), Text(label, style: const TextStyle(fontSize: 9, color: Color(0xFF554A45)))])));

  Widget _mobileReportChart(String title, List<double> values, Color color) {
    final min = values.isEmpty ? 0.0 : values.reduce((a,b) => a < b ? a : b);
    final max = values.isEmpty ? 0.0 : values.reduce((a,b) => a > b ? a : b);
    final points = values.length > 80 ? [for (var i=0; i<values.length; i += (values.length/80).ceil()) values[i]] : values;
    return Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0xFFEDE3DC))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF392522))),
        const SizedBox(height: 8),
        SizedBox(height: MediaQuery.orientationOf(context) == Orientation.landscape ? 112 : 86, width: double.infinity, child: points.length < 2 ? const Center(child: Text('Belum cukup data untuk grafik.', style: TextStyle(fontSize: 9, color: Colors.black45))) : CustomPaint(painter: _MobileMetricPainter(points, color))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Terendah ${min.toStringAsFixed(1)}', style: const TextStyle(fontSize: 8, color: Color(0xFF887A73))), Text('Tertinggi ${max.toStringAsFixed(1)}', style: const TextStyle(fontSize: 8, color: Color(0xFF887A73)))]),
      ]));
  }
}