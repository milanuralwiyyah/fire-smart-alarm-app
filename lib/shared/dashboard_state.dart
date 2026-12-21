part of '../screens/dashboard_screen.dart';

const Color _background = Color(0xFFFFF9F8);
const Color _cardColor = Color(0xFFFFF0EE);
const Color _statusCardColor = Color(0xFFFFDDE2);
const Color _accent = Color(0xFF9E5148);

Future<void> _showCenteredSuccess(BuildContext context, String message) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF2E9D62),
              size: 46,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WebAlert {
  _WebAlert(this.reading);
  final Reading reading;
  bool read = false;
}

class DashboardScreen extends StatefulWidget {
  final bool? webMode;
  const DashboardScreen({super.key, this.webMode});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  void _mobileSetState(VoidCallback fn) {
    setState(fn);
  }

  void _webSetState(VoidCallback fn) {
    final previousTab = _desktopTab;
    setState(fn);
    if (previousTab != _desktopTab) {
      if (_desktopTab == 1) {
        _loadHistoryPage(reset: true);
      }
      if (_desktopTab == 2 || _desktopTab == 5) {
        _loadReportData();
      }
    }
  }

  late final AnimationController _mobilePulseController;
  late final Stream<List<Reading>> _latestReadingsStream;

  // Data riwayat dan laporan dimuat terpisah dari stream Beranda.
  final List<Reading> _historyReadings = <Reading>[];
  ReadingHistoryCursor? _historyCursor;
  bool _historyHasMore = true;
  bool _historyLoading = false;
  Object? _historyError;
  int _historyRequestToken = 0;
  bool _historyNewestFirst = true;

  List<Reading> _reportReadings = <Reading>[];
  bool _reportLoading = false;
  Object? _reportError;
  int _reportRequestToken = 0;
  List<Reading> _dashboardTrend = <Reading>[];

  @override
  void initState() {
    super.initState();

    _mobilePulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    // Beranda hanya mendengarkan satu dokumen terbaru per ESP32.
    _latestReadingsStream = (widget.webMode ?? kIsWeb)
        ? _repository.getWebRecentReadings()
        : _repository.getLatestReadings();
    _loadDashboardTrend();
  }

  Future<void> _loadDashboardTrend() async {
    try {
      final page = await _repository.getReadingsPage(pageSize: 20);
      if (!mounted) return;
      setState(() => _dashboardTrend = page.readings.reversed.toList());
    } catch (_) {
      // Kegagalan grafik tidak boleh menghentikan pemantauan realtime.
    }
  }

  Future<void> _loadHistoryPage({bool reset = false}) async {
    if (!reset && (_historyLoading || !_historyHasMore)) return;
    if (reset) {
      _historyRequestToken++;
      _historyReadings.clear();
      _historyCursor = null;
      _historyHasMore = true;
      _historyError = null;
    }
    final token = _historyRequestToken;
    setState(() => _historyLoading = true);
    try {
      final page = await _repository.getReadingsPage(
        pageSize: widget.webMode == true || kIsWeb ? _webHistoryPageSize : 20,
        cursor: _historyCursor,
        deviceId: _selectedHistoryDevice,
        newestFirst: (widget.webMode ?? kIsWeb) ? _historyNewestFirst : true,
      );
      if (!mounted || token != _historyRequestToken) return;
      setState(() {
        if (widget.webMode ?? kIsWeb) {
          _historyReadings.clear();
        }
        _historyReadings.addAll(page.readings);
        _historyCursor = page.nextCursor;
        _historyHasMore = page.hasMore;
        _historyLoading = false;
        _historyError = null;
      });
    } catch (error) {
      if (!mounted || token != _historyRequestToken) return;
      setState(() {
        _historyLoading = false;
        _historyError = error;
        debugPrint('HISTORY ERROR: $error');
      });
    }
  }

  Future<void> _loadReportData() async {
    final token = ++_reportRequestToken;
    setState(() {
      _reportLoading = true;
      _reportError = null;
    });
    try {
      List<Reading> result;
      final isWeb = widget.webMode ?? kIsWeb;
      if (isWeb) {
        final range = _reportDateRange;
        if (range == null) {
          final now = DateTime.now();
          result = await _repository.getReadingsByDateRange(
            startDate: now.subtract(const Duration(days: 7)),
            endDate: now,
            limitPerDevice: 100,
          );
        } else {
          result = await _repository.getReadingsByDateRange(
            startDate: range.start,
            endDate: range.end,
            limitPerDevice: 100,
          );
        }
      } else {
        final now = DateTime.now();
        final duration = _reportDateRange != null
            ? null
            : _mobileReportPeriod == '1 jam'
            ? const Duration(hours: 1)
            : _mobileReportPeriod == '7 hari'
            ? const Duration(days: 7)
            : const Duration(hours: 24);
        final start = _reportDateRange != null
            ? DateTime(
                _reportDateRange!.start.year,
                _reportDateRange!.start.month,
                _reportDateRange!.start.day,
              )
            : now.subtract(duration!);
        final end = _reportDateRange != null
            ? DateTime(
                _reportDateRange!.end.year,
                _reportDateRange!.end.month,
                _reportDateRange!.end.day + 1,
              )
            : now;
        result = await _repository.getReadingsByTimestampRange(
          startDateTime: start,
          endDateTime: end,
        );
      }
      if (!mounted || token != _reportRequestToken) return;
      setState(() {
        _reportReadings = result;
        _reportLoading = false;
      });
    } catch (error) {
      if (!mounted || token != _reportRequestToken) return;
      setState(() {
        _reportLoading = false;
        _reportError = error;
        debugPrint('REPORT ERROR: $error');
      });
    }
  }

  @override
  void dispose() {
    _mobilePulseController.dispose();
    super.dispose();
  }

  final ReadingRepository _repository = ReadingRepository();
  int _mobileTab = 0;
  int _desktopTab = 0;
  final List<_WebAlert> _webAlerts = [];
  final Map<String, Reading> _webLastReading = {};
  bool _webAlertInitialized = false;

  void _observeWebAlerts(List<Reading> latest) {
    final initial = !_webAlertInitialized;
    _webAlertInitialized = true;
    final freshAlerts = <Reading>[];
    for (final r in latest) {
      final previous = _webLastReading[r.deviceId];
      if (previous != null && !r.timestamp.isAfter(previous.timestamp))
        continue;
      _webLastReading[r.deviceId] = r;
      final status = r.status.toLowerCase();
      final age = DateTime.now().difference(r.timestamp);
      if (!initial &&
          age >= Duration.zero &&
          age <= const Duration(minutes: 5) &&
          (status == 'warning' || status == 'danger') &&
          previous?.status.toLowerCase() != status) {
        _webAlerts.insert(0, _WebAlert(r));
        freshAlerts.add(r);
      }
    }
    if (_webAlerts.length > 50) _webAlerts.removeRange(50, _webAlerts.length);
    if (freshAlerts.isNotEmpty)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        for (final r in freshAlerts) {
          final danger = r.status.toLowerCase() == 'danger';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: danger
                  ? Colors.red.shade800
                  : Colors.orange.shade900,
              duration: const Duration(seconds: 8),
              content: Text(
                '${_webDeviceName(r.deviceId)}: ${danger ? 'Danger' : 'Warning'}. Periksa kondisi sesuai prosedur keselamatan.',
              ),
            ),
          );
        }
      });
  }

  String _webChartDevice = 'ESP32_001';
  int _webChartCount = 20;
  int _desktopHistoryCount = 20;
  static const int _webHistoryPageSize = 15;
  DateTimeRange? _reportDateRange;
  String _reportStatus = 'Semua';
  String _reportArea = 'Semua perangkat';
  int _reportMetric = 0;
  String _selectedDetailDevice = 'Semua perangkat';
  String _selectedHistoryDevice = 'Semua perangkat';
  int _reportVisibleCount = 40;
  String _mobileHomeDevice = 'Semua perangkat';
  String _mobileHistoryStatus = 'Semua';
  String _mobileReportPeriod = '24 jam';
  bool _mobileNotificationsEnabled = true;

  String? _lastNotifiedStatus;
  String? _lastNotifiedDevice;
  Future<void> _pickReportDateRange() async {
    final now = DateTime.now();
    final initialStart =
        _reportDateRange?.start ?? DateTime(now.year, now.month, now.day);
    DateTime visibleMonth = DateTime(initialStart.year, initialStart.month);
    DateTime? start = _reportDateRange?.start;
    DateTime? end = _reportDateRange?.end;

    final picked = await showDialog<DateTimeRange>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final firstDay = DateTime(visibleMonth.year, visibleMonth.month, 1);
          final daysInMonth = DateUtils.getDaysInMonth(
            visibleMonth.year,
            visibleMonth.month,
          );
          // Sunday-first calendar, matching the familiar desktop calendar layout.
          final leading = firstDay.weekday % 7;
          final cells = ((leading + daysInMonth + 6) ~/ 7) * 7;
          String format(DateTime d) => '${d.day}/${d.month}/${d.year}';
          bool sameDay(DateTime? a, DateTime b) =>
              a != null &&
              a.year == b.year &&
              a.month == b.month &&
              a.day == b.day;
          bool inRange(DateTime d) =>
              start != null &&
              end != null &&
              !d.isBefore(DateUtils.dateOnly(start!)) &&
              !d.isAfter(DateUtils.dateOnly(end!));

          return Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 350),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Pilih periode laporan',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF352725),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => setDialogState(
                            () => visibleMonth = DateTime(
                              visibleMonth.year,
                              visibleMonth.month - 1,
                            ),
                          ),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              '${_monthName(visibleMonth.month)} ${visibleMonth.year}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setDialogState(
                            () => visibleMonth = DateTime(
                              visibleMonth.year,
                              visibleMonth.month + 1,
                            ),
                          ),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children:
                          ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab']
                              .map(
                                (d) => Expanded(
                                  child: Center(
                                    child: Text(
                                      d,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                    const SizedBox(height: 6),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: cells,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 3,
                            crossAxisSpacing: 3,
                          ),
                      itemBuilder: (context, index) {
                        final day = index - leading + 1;
                        if (day < 1 || day > daysInMonth)
                          return const SizedBox.shrink();
                        final date = DateTime(
                          visibleMonth.year,
                          visibleMonth.month,
                          day,
                        );
                        final selected =
                            sameDay(start, date) || sameDay(end, date);
                        final range = inRange(date);
                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setDialogState(() {
                            if (start == null ||
                                end != null ||
                                date.isBefore(start!)) {
                              start = date;
                              end = null;
                            } else {
                              end = date;
                            }
                          }),
                          child: Container(
                            decoration: BoxDecoration(
                              color: selected
                                  ? _accent
                                  : range
                                  ? _cardColor
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 12,
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF352725),
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        start == null
                            ? 'Pilih tanggal mulai'
                            : end == null
                            ? 'Mulai: ${format(start!)} · Pilih tanggal akhir'
                            : '${format(start!)} – ${format(end!)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text(
                            'Batal',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                        const SizedBox(width: 6),
                        FilledButton(
                          onPressed: start != null && end != null
                              ? () => Navigator.pop(
                                  dialogContext,
                                  DateTimeRange(
                                    start: DateUtils.dateOnly(start!),
                                    end: DateUtils.dateOnly(end!),
                                  ),
                                )
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: _accent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          child: const Text(
                            'Terapkan',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _reportDateRange = picked;
        _reportVisibleCount = 40;
      });
      _loadReportData();
    }
  }

  String _monthName(int month) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return months[month - 1];
  }

  Widget _buildMobileOverview(List<Reading> deviceReadings) {
    final danger = deviceReadings
        .where((r) => r.status.toLowerCase() == 'danger')
        .length;
    final warning = deviceReadings
        .where((r) => r.status.toLowerCase() == 'warning')
        .length;
    final normal = deviceReadings.length - danger - warning;
    final Color stateColor = danger > 0
        ? const Color(0xFFC62828)
        : warning > 0
        ? const Color(0xFFE58A18)
        : const Color(0xFF21865D);
    final String stateLabel = danger > 0
        ? 'Bahaya terdeteksi'
        : warning > 0
        ? 'Perlu perhatian'
        : 'Semua perangkat normal';

    Widget countItem(String label, int value, Color color) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: const BorderRadius.all(Radius.circular(12)),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Color(0xFF675A57)),
            ),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE1DF)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pemantauan Laboratorium',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF81716E),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                danger > 0
                    ? Icons.warning_rounded
                    : warning > 0
                    ? Icons.info_rounded
                    : Icons.check_circle_rounded,
                color: stateColor,
                size: 23,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  stateLabel,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: stateColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              countItem('Normal', normal, const Color(0xFF21865D)),
              const SizedBox(width: 8),
              countItem('Warning', warning, const Color(0xFFE58A18)),
              const SizedBox(width: 8),
              countItem('Danger', danger, const Color(0xFFC62828)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${deviceReadings.length} perangkat terpantau • data diperbarui secara real-time',
            style: const TextStyle(fontSize: 11, color: Color(0xFF81716E)),
          ),
        ],
      ),
    );
  }

  Widget _buildLatestReadingsSection(List<Reading> deviceReadings) {
    final deviceIds =
        deviceReadings
            .map(
              (reading) => reading.deviceId.trim().isEmpty
                  ? 'Perangkat tanpa ID'
                  : reading.deviceId.trim(),
            )
            .toSet()
            .toList()
          ..sort();

    final selectedDevice =
        _selectedDetailDevice == 'Semua perangkat' ||
            deviceIds.contains(_selectedDetailDevice)
        ? _selectedDetailDevice
        : 'Semua perangkat';

    final selectedReadings = selectedDevice == 'Semua perangkat'
        ? deviceReadings
        : deviceReadings.where((reading) {
            final id = reading.deviceId.trim().isEmpty
                ? 'Perangkat tanpa ID'
                : reading.deviceId.trim();
            return id == selectedDevice;
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 430;
            const heading = Text(
              'Detail Pembacaan Terbaru',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF352725),
              ),
            );
            final filterFontSize = MediaQuery.sizeOf(context).width < 900
                ? 14.0
                : 12.0;
            final filter = DropdownButtonFormField<String>(
              value: selectedDevice,
              isExpanded: true,
              style: TextStyle(fontSize: filterFontSize, color: Colors.black87),
              selectedItemBuilder: (context) =>
                  ['Semua perangkat', ...deviceIds]
                      .map(
                        (id) => Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            id,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: filterFontSize,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      )
                      .toList(),
              decoration: InputDecoration(
                labelText: 'Pilih perangkat',
                labelStyle: TextStyle(fontSize: filterFontSize),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                  borderSide: const BorderSide(color: Color(0xFFE8DAD7)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                  borderSide: const BorderSide(color: Color(0xFFE8DAD7)),
                ),
              ),
              items: [
                DropdownMenuItem(
                  value: 'Semua perangkat',
                  child: Text(
                    'Semua perangkat',
                    style: TextStyle(fontSize: filterFontSize),
                  ),
                ),
                ...deviceIds.map(
                  (id) => DropdownMenuItem(
                    value: id,
                    child: Text(
                      id,
                      style: TextStyle(fontSize: filterFontSize),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (value) {
                if (value != null)
                  setState(() => _selectedDetailDevice = value);
              },
            );
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  heading,
                  const SizedBox(height: 10),
                  SizedBox(width: double.infinity, child: filter),
                ],
              );
            }
            return Row(
              children: [
                const Expanded(child: heading),
                const SizedBox(width: 12),
                SizedBox(width: 200, child: filter),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        if (selectedReadings.isEmpty)
          const Text('Belum ada pembacaan sensor.')
        else
          ...selectedReadings.map((reading) {
            final deviceId = reading.deviceId.trim().isEmpty
                ? 'Perangkat tanpa ID'
                : reading.deviceId.trim();
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _cardColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.memory, color: _accent, size: 20),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          deviceId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatDateTime(reading.timestamp),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildStatusCard(reading),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 420;
                      if (compact) {
                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _buildSensorCard(
                                    icon: Icons.thermostat,
                                    title: 'Temperature',
                                    value:
                                        '${reading.temperature.toStringAsFixed(1)} °C',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSensorCard(
                                    icon: Icons.water_drop,
                                    title: 'Humidity',
                                    value:
                                        '${reading.humidity.toStringAsFixed(1)} %',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _buildMq2Card(reading),
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(
                            child: _buildSensorCard(
                              icon: Icons.thermostat,
                              title: 'Temperature',
                              value:
                                  '${reading.temperature.toStringAsFixed(1)} °C',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildSensorCard(
                              icon: Icons.water_drop,
                              title: 'Humidity',
                              value: '${reading.humidity.toStringAsFixed(1)} %',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: _buildMq2Card(reading)),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mode ditentukan oleh platform, bukan lebar jendela/perangkat.
    final isWeb = widget.webMode ?? kIsWeb;
    return Scaffold(
      backgroundColor: isWeb ? _background : const Color(0xFFFBF4EC),
      appBar: null,

      bottomNavigationBar: isWeb
          ? null
          : BottomNavigationBar(
              currentIndex: _mobileTab,
              selectedItemColor: _accent,
              unselectedItemColor: const Color(0xFF817674),
              backgroundColor: const Color(0xFFFFFCF8),
              elevation: 8,
              selectedFontSize: 11,
              unselectedFontSize: 10,
              iconSize: 22,
              showUnselectedLabels: true,
              type: BottomNavigationBarType.fixed,
              onTap: (i) {
                setState(() => _mobileTab = i);
                if (i == 1) _loadHistoryPage(reset: true);
                if (i == 2) _loadReportData();
              },
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_rounded),
                  label: 'Beranda',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.list_alt_rounded),
                  label: 'Riwayat',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.assessment_rounded),
                  label: 'Laporan',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.settings_rounded),
                  label: 'Pengaturan',
                ),
              ],
            ),
      body: StreamBuilder<List<Reading>>(
        // Stream realtime hanya untuk Beranda dan status perangkat.
        stream: _latestReadingsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }
          if (snapshot.hasError) {
            return _message(
              'Data tidak dapat dibaca',
              'Periksa koneksi internet dan pengaturan Firebase.\n${snapshot.error}',
            );
          }
          final readings = snapshot.data ?? [];
          if (!isWeb && _mobileTab == 1) {
            return _buildMobileHistoryScreen(_historyReadings);
          }
          if (!isWeb && _mobileTab == 2) {
            return _buildMobileReportScreen(_reportReadings);
          }
          if (readings.isEmpty) {
            if (!isWeb && _mobileTab == 3) {
              return MobileSettingsScreen(
                embedded: true,
                onBack: () => setState(() => _mobileTab = 0),
                notificationsEnabled: _mobileNotificationsEnabled,
                onNotificationsChanged: (enabled) =>
                    setState(() => _mobileNotificationsEnabled = enabled),
              );
            }
            return _message(
              'Belum ada data sensor',
              'Data dari Firebase akan tampil di halaman ini.',
            );
          }
          const historyDeviceIds = ['ESP32_001', 'ESP32_002'];
          final selectedHistoryDevice =
              _selectedHistoryDevice == 'Semua perangkat' ||
                  historyDeviceIds.contains(_selectedHistoryDevice)
              ? _selectedHistoryDevice
              : 'Semua perangkat';
          final historyDeviceReadings = _historyReadings;

          // Ambil pembacaan terbaru untuk SETIAP ESP32 berdasarkan deviceId.
          // Stream Firestore tetap satu, tetapi dashboard tidak lagi hanya
          // menggunakan readings.first (yang sebelumnya mewakili satu device).
          final latestByDevice = <String, Reading>{};
          for (final reading in readings) {
            final id = reading.deviceId.trim().isEmpty
                ? 'Perangkat tanpa ID'
                : reading.deviceId.trim();
            final previous = latestByDevice[id];
            if (previous == null ||
                reading.timestamp.isAfter(previous.timestamp)) {
              latestByDevice[id] = reading;
            }
          }
          final deviceReadings = latestByDevice.values.toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
          final latest = readings.first;
          final currentStatus = latest.status.toLowerCase();

          if (isWeb) _observeWebAlerts(deviceReadings);
          if ((!isWeb && _mobileNotificationsEnabled) &&
              (currentStatus == 'warning' || currentStatus == 'danger')) {
            if (_lastNotifiedStatus != latest.status ||
                _lastNotifiedDevice != latest.deviceId) {
              _lastNotifiedStatus = latest.status;
              _lastNotifiedDevice = latest.deviceId;

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;

                NotificationService.showStatusNotification(
                  status: latest.status,
                  temperature: latest.temperature,
                  smoke: latest.smoke,
                );
              });
            }
          } else {
            _lastNotifiedStatus = null;
            _lastNotifiedDevice = null;
          }
          final trend = _dashboardTrend.isNotEmpty
              ? _dashboardTrend
              : readings.reversed.toList();
          if (!isWeb) {
            if (_mobileTab == 3)
              return MobileSettingsScreen(
                embedded: true,
                onBack: () => setState(() => _mobileTab = 0),
                notificationsEnabled: _mobileNotificationsEnabled,
                onNotificationsChanged: (enabled) =>
                    setState(() => _mobileNotificationsEnabled = enabled),
              );
            return this._buildMobileHomeScreen(deviceReadings);
          }
          return _buildWebDashboard(
            readings: readings,
            deviceReadings: deviceReadings,
            historyDeviceReadings: historyDeviceReadings,
            reportReadings: _reportReadings,
            historyLoading: _historyLoading,
            historyError: _historyError,
            historyHasMore: _historyHasMore,
            onLoadMoreHistory: () => _loadHistoryPage(),
            onResetHistory: () => _loadHistoryPage(reset: true),
            onHistoryDeviceChanged: (value) {
              setState(() => _selectedHistoryDevice = value);
              _loadHistoryPage(reset: true);
            },
            historyNewestFirst: _historyNewestFirst,
            onHistorySortChanged: (newestFirst) {
              if (_historyNewestFirst == newestFirst) return;
              setState(() => _historyNewestFirst = newestFirst);
              _loadHistoryPage(reset: true);
            },

            reportLoading: _reportLoading,
            trend: trend,
            latest: latest,
            historyDeviceIds: historyDeviceIds,
            selectedHistoryDevice: selectedHistoryDevice,
          );
        },
      ),
    );
  }

  Widget _buildStickyReportFilter() {
    final filtered = _reportReadings.where((reading) {
      final areaMatches =
          _reportArea == 'Semua perangkat' || reading.deviceId == _reportArea;
      final statusMatches =
          _reportStatus == 'Semua' ||
          reading.status.toLowerCase() == _reportStatus.toLowerCase();
      final range = _reportDateRange;
      final dateMatches =
          range == null ||
          (!reading.timestamp.isBefore(
                DateTime(range.start.year, range.start.month, range.start.day),
              ) &&
              reading.timestamp.isBefore(
                DateTime(range.end.year, range.end.month, range.end.day + 1),
              ));
      return areaMatches && statusMatches && dateMatches;
    }).toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: SizedBox(
          width: double.infinity,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF0E2DF)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D6D332D),
                  blurRadius: 18,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: const BorderRadius.all(Radius.circular(12)),
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        color: _accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Filter laporan',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF352725),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Sesuaikan periode dan status sensor',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (MediaQuery.sizeOf(context).width >= 900)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: filtered.isEmpty || _reportLoading
                                ? null
                                : () => _showPdfExportOptions(filtered),
                            icon: const Icon(Icons.picture_as_pdf_rounded),
                            label: const Text('Ekspor PDF'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: filtered.isEmpty || _reportLoading
                                ? null
                                : () => _showCsvExportOptions(filtered),
                            icon: const Icon(Icons.table_view_rounded),
                            label: const Text('Ekspor Excel'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 200,
                      child: DropdownButtonFormField<String>(
                        value: _reportArea,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Area',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Semua perangkat',
                            child: Text('Semua Area'),
                          ),
                          DropdownMenuItem(
                            value: 'ESP32_001',
                            child: Text('Area Depan'),
                          ),
                          DropdownMenuItem(
                            value: 'ESP32_002',
                            child: Text('Area Belakang'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null)
                            setState(() {
                              _reportArea = v;
                              _reportVisibleCount = 40;
                            });
                        },
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _pickReportDateRange,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _accent,
                        side: const BorderSide(color: Color(0xFFE3C9C4)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.calendar_month_rounded, size: 19),
                      label: Text(
                        _reportDateRange == null
                            ? 'Semua tanggal'
                            : '${_dateOnly(_reportDateRange!.start)} – ${_dateOnly(_reportDateRange!.end)}',
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      height: 50,
                      child: DropdownButtonFormField<String>(
                        initialValue: _reportStatus,
                        isExpanded: true,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF352725),
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Status sensor',
                          labelStyle: const TextStyle(
                            fontSize: 12,
                            color: _accent,
                          ),
                          prefixIcon: const Icon(
                            Icons.sensors_rounded,
                            color: _accent,
                            size: 18,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFFFFBFA),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE3C9C4),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE3C9C4),
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Semua',
                            child: Text('Semua status'),
                          ),
                          DropdownMenuItem(
                            value: 'Normal',
                            child: Text('Normal'),
                          ),
                          DropdownMenuItem(
                            value: 'Warning',
                            child: Text('Warning'),
                          ),
                          DropdownMenuItem(
                            value: 'Danger',
                            child: Text('Danger'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _reportStatus = value;
                              _reportVisibleCount = 40;
                            });
                          }
                        },
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => setState(() {
                        _reportDateRange = null;
                        _reportArea = 'Semua perangkat';
                        _reportStatus = 'Semua';
                        _reportVisibleCount = 40;
                      }),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF675A57),
                        side: const BorderSide(color: Color(0xFFE8DEDC)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        textStyle: const TextStyle(fontSize: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.restart_alt_rounded, size: 19),
                      label: const Text('Reset'),
                    ),
                    if (MediaQuery.sizeOf(context).width < 900) ...[
                      FilledButton.icon(
                        onPressed: filtered.isEmpty || _reportLoading
                            ? null
                            : () => _showPdfExportOptions(filtered),
                        icon: const Icon(Icons.picture_as_pdf_rounded),
                        label: const Text('Ekspor PDF'),
                      ),
                      FilledButton.icon(
                        onPressed: filtered.isEmpty || _reportLoading
                            ? null
                            : () => _showCsvExportOptions(filtered),
                        icon: const Icon(Icons.table_view_rounded),
                        label: const Text('Ekspor Excel'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportSection(List<Reading> readings) {
    final filtered = readings.where((reading) {
      final statusMatches =
          _reportStatus == 'Semua' ||
          reading.status.toLowerCase() == _reportStatus.toLowerCase();
      final range = _reportDateRange;
      final dateMatches =
          range == null ||
          (!reading.timestamp.isBefore(
                DateTime(range.start.year, range.start.month, range.start.day),
              ) &&
              reading.timestamp.isBefore(
                DateTime(range.end.year, range.end.month, range.end.day + 1),
              ));
      return statusMatches && dateMatches;
    }).toList();

    final dangerCount = filtered
        .where((r) => r.status.toLowerCase() == 'danger')
        .length;
    final warningCount = filtered
        .where((r) => r.status.toLowerCase() == 'warning')
        .length;
    final normalCount = filtered
        .where((r) => r.status.toLowerCase() == 'normal')
        .length;
    final averageTemp = filtered.isEmpty
        ? 0.0
        : filtered.map((r) => r.temperature).reduce((a, b) => a + b) /
              filtered.length;
    final averageHumidity = filtered.isEmpty
        ? 0.0
        : filtered.map((r) => r.humidity).reduce((a, b) => a + b) /
              filtered.length;
    final averageSmoke = filtered.isEmpty
        ? 0.0
        : filtered.map((r) => r.smoke).reduce((a, b) => a + b) /
              filtered.length;
    final chartReadings = filtered.reversed.toList();
    // Batasi titik grafik agar CustomPainter tidak menggambar ribuan titik.
    const maxChartPoints = 180;
    final chartStep = chartReadings.length > maxChartPoints
        ? (chartReadings.length / maxChartPoints).ceil()
        : 1;
    final chartPoints = chartStep == 1
        ? chartReadings
        : [
            for (var i = 0; i < chartReadings.length; i += chartStep)
              chartReadings[i],
          ];
    final visibleMobileCount = _reportVisibleCount.clamp(0, filtered.length);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;
    final isNarrow = screenWidth < 1100;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!(widget.webMode == true || kIsWeb)) ...[
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Laporan Monitoring Sensor',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              const Text(
                'Ringkasan dan riwayat pembacaan sensor berdasarkan periode dan status.',
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFF0E2DF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D6D332D),
                      blurRadius: 18,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: _cardColor,
                            borderRadius: const BorderRadius.all(Radius.circular(12)),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            color: _accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Filter laporan',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF352725),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Sesuaikan periode dan status sensor',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isMobile)
                          FilledButton.icon(
                            onPressed: filtered.isEmpty
                                ? null
                                : () => _showPdfExportOptions(filtered),
                            icon: const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 18,
                            ),
                            label: const Text('Ekspor PDF'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              textStyle: const TextStyle(fontSize: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: const BorderRadius.all(Radius.circular(12)),
                              ),
                            ),
                          ),
                        if (!isMobile)
                          FilledButton.icon(
                            onPressed: filtered.isEmpty
                                ? null
                                : () => _showCsvExportOptions(filtered),
                            icon: const Icon(
                              Icons.table_view_rounded,
                              size: 18,
                            ),
                            label: const Text('Ekspor Excel'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: const BorderRadius.all(Radius.circular(12)),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickReportDateRange,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _accent,
                            side: const BorderSide(color: Color(0xFFE3C9C4)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: const BorderRadius.all(Radius.circular(12)),
                            ),
                          ),
                          icon: const Icon(
                            Icons.calendar_month_rounded,
                            size: 19,
                          ),
                          label: Text(
                            _reportDateRange == null
                                ? 'Semua tanggal'
                                : '${_dateOnly(_reportDateRange!.start)} – ${_dateOnly(_reportDateRange!.end)}',
                          ),
                        ),
                        if (isMobile)
                          FilledButton.icon(
                            onPressed: filtered.isEmpty
                                ? null
                                : () => _showPdfExportOptions(filtered),
                            icon: const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 18,
                            ),
                            label: const Text('Ekspor PDF'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                              textStyle: const TextStyle(fontSize: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: const BorderRadius.all(Radius.circular(12)),
                              ),
                            ),
                          ),
                        SizedBox(
                          width: 200,
                          height: 50,
                          child: DropdownButtonFormField<String>(
                            initialValue: _reportStatus,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF352725),
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: 'Status sensor',
                              labelStyle: const TextStyle(
                                fontSize: 12,
                                color: _accent,
                              ),
                              prefixIcon: const Icon(
                                Icons.sensors_rounded,
                                color: _accent,
                                size: 18,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFFFFBFA),
                              border: OutlineInputBorder(
                                borderRadius: const BorderRadius.all(Radius.circular(12)),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE3C9C4),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: const BorderRadius.all(Radius.circular(12)),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE3C9C4),
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Semua',
                                child: Text('Semua status'),
                              ),
                              DropdownMenuItem(
                                value: 'Normal',
                                child: Text('Normal'),
                              ),
                              DropdownMenuItem(
                                value: 'Warning',
                                child: Text('Warning'),
                              ),
                              DropdownMenuItem(
                                value: 'Danger',
                                child: Text('Danger'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _reportStatus = value;
                                  _reportVisibleCount = 40;
                                });
                              }
                            },
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _reportDateRange = null;
                              _reportStatus = 'Semua';
                              _reportVisibleCount = 40;
                            });
                            _loadReportData();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF675A57),
                            side: const BorderSide(color: Color(0xFFE8DEDC)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            textStyle: const TextStyle(fontSize: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: const BorderRadius.all(Radius.circular(12)),
                            ),
                          ),
                          icon: const Icon(Icons.restart_alt_rounded, size: 19),
                          label: const Text('Reset'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1000
                    ? 4
                    : constraints.maxWidth >= 600
                    ? 2
                    : 1;
                const gap = 12.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    SizedBox(
                      width: width,
                      child: _reportSummaryCard(
                        'Total Data',
                        '${filtered.length}',
                        Icons.sensors,
                        _accent,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _reportSummaryCard(
                        'Normal',
                        '$normalCount',
                        Icons.check_circle,
                        Colors.green,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _reportSummaryCard(
                        'Warning',
                        '$warningCount',
                        Icons.warning_amber,
                        Colors.orange,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _reportSummaryCard(
                        'Danger',
                        '$dangerCount',
                        Icons.warning,
                        Colors.red,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 900 ? 3 : 1;
                const gap = 12.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    SizedBox(
                      width: width,
                      child: _reportMetricCard(
                        'Rata-rata Suhu',
                        '${averageTemp.toStringAsFixed(1)} °C',
                        Icons.thermostat,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _reportMetricCard(
                        'Rata-rata Kelembapan',
                        '${averageHumidity.toStringAsFixed(1)} %',
                        Icons.water_drop,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _reportMetricCard(
                        'Rata-rata Asap',
                        '${averageSmoke.toStringAsFixed(1)} ppm',
                        Icons.air,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Grafik Sensor',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (filtered.length < 2)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Minimal dua data diperlukan untuk menampilkan grafik.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1000
                      ? 3
                      : isNarrow
                      ? 1
                      : 2;
                  const gap = 12.0;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: width,
                        child: _reportChartCard(
                          'Suhu (°C)',
                          chartPoints.map((r) => r.temperature).toList(),
                          _accent,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _reportChartCard(
                          'Kelembapan (%)',
                          chartPoints.map((r) => r.humidity).toList(),
                          Colors.blue,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _reportChartCard(
                          'Asap (ppm)',
                          chartPoints.map((r) => r.smoke).toList(),
                          Colors.deepOrange,
                        ),
                      ),
                    ],
                  );
                },
              ),
            const SizedBox(height: 20),
            Text(
              'Detail Data (${filtered.length} data)',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Tidak ada data untuk filter yang dipilih.',
                  textAlign: TextAlign.center,
                ),
              )
            else if (MediaQuery.sizeOf(context).width < 600)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tampilkan bertahap supaya ribuan kartu tidak dibuat sekaligus.
                  for (var i = 0; i < visibleMobileCount; i++)
                    _mobileReportDataCard(filtered[i], i + 1),
                  if (visibleMobileCount < filtered.length) ...[
                    const SizedBox(height: 4),
                    Center(
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _reportVisibleCount = (_reportVisibleCount + 40)
                              .clamp(0, filtered.length);
                        }),
                        icon: const Icon(Icons.expand_more_rounded),
                        label: Text(
                          'Tampilkan 40 data lagi (${filtered.length - visibleMobileCount} tersisa)',
                        ),
                      ),
                    ),
                  ],
                ],
              )
            else ...[
              _desktopHistoryTable(filtered.take(visibleMobileCount).toList()),
              if (visibleMobileCount < filtered.length) ...[
                const SizedBox(height: 8),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _reportVisibleCount = (_reportVisibleCount + 40).clamp(
                        0,
                        filtered.length,
                      );
                    }),
                    icon: const Icon(Icons.expand_more_rounded),
                    label: Text(
                      'Tampilkan 40 data lagi (${filtered.length - visibleMobileCount} tersisa)',
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _mobileReportDataCard(Reading reading, int number) {
    final status = reading.status.toUpperCase();
    final color = _statusColor(status);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border.all(color: const Color(0xFFE8DEDC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Data #$number',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _statusLabel(status),
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatDateTime(reading.timestamp),
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const Divider(height: 18),
          _reportDataRow(
            'Suhu',
            '${reading.temperature.toStringAsFixed(1)} °C',
            Icons.thermostat,
          ),
          const SizedBox(height: 8),
          _reportDataRow(
            'Kelembapan',
            '${reading.humidity.toStringAsFixed(1)} %',
            Icons.water_drop,
          ),
          const SizedBox(height: 8),
          _reportDataRow(
            'Asap',
            '${reading.smoke.toStringAsFixed(0)} ppm',
            Icons.air,
          ),
        ],
      ),
    );
  }

  Widget _reportDataRow(String label, String value, IconData icon) => Row(
    children: [
      Icon(icon, size: 17, color: _accent),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
      Text(
        value,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    ],
  );

  Widget _reportSummaryCard(
    String title,
    String count,
    IconData icon,
    Color color,
  ) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFEDE1DF)),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                count,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _reportMetricCard(String title, String value, IconData icon) =>
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEDE1DF)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: _accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _reportChartCard(String title, List<double> values, Color color) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEDE1DF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              width: double.infinity,
              child: CustomPaint(painter: _ReportLinePainter(values, color)),
            ),
            const SizedBox(height: 6),
            const Text(
              'Urutan waktu: data lama ke terbaru',
              style: TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ],
        ),
      );

  Future<void> _showExportOptionsDialog({
    required String title,
    required String description,
    required VoidCallback onPrint,
    required VoidCallback onSave,
    required String printLabel,
    required String saveLabel,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: _accent,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(color: Color(0xFFEDE1DF)),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    onPrint();
                  },
                  icon: const Icon(Icons.print_rounded),
                  label: Text(printLabel),
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
                const SizedBox(height: 9),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    onSave();
                  },
                  icon: const Icon(Icons.save_alt_rounded),
                  label: Text(saveLabel),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _accent,
                    side: const BorderSide(color: Color(0xFFE6D2CE)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCsvExportOptions(List<Reading> readings) async {
    await _showExportOptionsDialog(
      title: 'Ekspor Excel',
      description: 'Pilih untuk membuka laporan Excel agar dapat dicetak, atau simpan file CSV.',
      printLabel: 'Cetak laporan',
      saveLabel: 'Simpan file Excel (CSV)',
      onPrint: () => _printCsvReport(readings),
      onSave: () => _saveCsvReport(readings),
    );
  }

  Future<void> _showPdfExportOptions(List<Reading> readings) async {
    await _showExportOptionsDialog(
      title: 'Ekspor PDF',
      description: 'Pilih apakah laporan akan langsung dicetak atau disimpan sebagai file PDF.',
      printLabel: 'Cetak laporan',
      saveLabel: 'Simpan file PDF',
      onPrint: () => _printReportPdf(readings),
      onSave: () => _saveReportPdf(readings),
    );
  }

  List<List<String>> _reportCsvRows(List<Reading> readings) => [
    [
      'Waktu',
      'Perangkat',
      'Status',
      'Suhu (°C)',
      'Kelembapan (%)',
      'Asap (ppm)',
    ],
    ...readings.map(
      (r) => [
        _formatDateTime(r.timestamp),
        r.deviceId,
        _statusLabel(r.status.toUpperCase()),
        r.temperature.toStringAsFixed(1),
        r.humidity.toStringAsFixed(1),
        r.smoke.toStringAsFixed(0),
      ],
    ),
  ];

  String _reportCsvContent(List<Reading> readings) {
    String cell(String value) => '"${value.replaceAll('"', '""')}"';
    return '\uFEFF' +
        _reportCsvRows(readings)
            .map((row) => row.map(cell).join(','))
            .join('\r\n');
  }

  Future<void> _saveCsvReport(List<Reading> readings) async {
    final bytes = Uint8List.fromList(utf8.encode(_reportCsvContent(readings)));
    final path = await FilePicker.saveFile(
      dialogTitle: 'Simpan laporan Fire Smart Alarm',
      fileName: 'Laporan_Fire_Smart_Alarm.csv',
      type: FileType.custom,
      allowedExtensions: ['csv'],
      bytes: bytes,
    );
    if (!mounted) return;
    if (kIsWeb || path != null) {
      await _showCenteredSuccess(context, 'File Excel berhasil disimpan.');
    }
  }

  Future<void> _printCsvReport(List<Reading> readings) async {
    // Pada web, buka dialog cetak browser menggunakan layout laporan PDF.
    // Pada Android/desktop, buka CSV di aplikasi spreadsheet.
    if (kIsWeb) {
      await _printReportPdf(readings);
      return;
    }
    // Buka CSV sementara langsung di aplikasi spreadsheet tanpa meminta
    // pengguna memilih lokasi penyimpanan terlebih dahulu. Pencetakan
    // dilakukan dari aplikasi spreadsheet yang terbuka.
    final directory = await getTemporaryDirectory();
    final file = File(
      '${directory.path}${Platform.pathSeparator}Laporan_Fire_Smart_Alarm.csv',
    );
    await file.writeAsBytes(
      Uint8List.fromList(utf8.encode(_reportCsvContent(readings))),
      flush: true,
    );
    final result = await OpenFilex.open(file.path);
    if (!mounted) return;
    if (result.type != ResultType.done) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tidak ada aplikasi spreadsheet untuk membuka laporan. Silakan instal Excel atau aplikasi spreadsheet.',
          ),
        ),
      );
    }
  }

  Future<void> _printReportPdf(List<Reading> readings) async {
    final pdf = pw.Document();
    final normal = readings
        .where((r) => r.status.toLowerCase() == 'normal')
        .length;
    final warning = readings
        .where((r) => r.status.toLowerCase() == 'warning')
        .length;
    final danger = readings
        .where((r) => r.status.toLowerCase() == 'danger')
        .length;
    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text(
            'Laporan Monitoring Sensor Fire Smart Alarm',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Tanggal ekspor: ${_formatDateTime(DateTime.now())}'),
          pw.Text(
            'Periode: ${_reportDateRange == null ? 'Semua tanggal' : '${_dateOnly(_reportDateRange!.start)} - ${_dateOnly(_reportDateRange!.end)}'}',
          ),
          pw.Text('Filter status: $_reportStatus'),
          pw.SizedBox(height: 12),
          pw.Text(
            'Ringkasan: ${readings.length} data | Normal: $normal | Warning: $warning | Danger: $danger',
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: [
              'Waktu',
              'Suhu (°C)',
              'Kelembapan (%)',
              'Asap (ppm)',
              'Status',
            ],
            data: readings
                .map(
                  (r) => [
                    _formatDateTime(r.timestamp),
                    r.temperature.toStringAsFixed(1),
                    r.humidity.toStringAsFixed(1),
                    r.smoke.toStringAsFixed(1),
                    _statusLabel(r.status.toUpperCase()),
                  ],
                )
                .toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'laporan_fire_smart_alarm.pdf',
    );
  }

  Future<void> _saveReportPdf(List<Reading> readings) async {
    final pdf = pw.Document();
    final normal = readings
        .where((r) => r.status.toLowerCase() == 'normal')
        .length;
    final warning = readings
        .where((r) => r.status.toLowerCase() == 'warning')
        .length;
    final danger = readings
        .where((r) => r.status.toLowerCase() == 'danger')
        .length;
    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text(
            'Laporan Monitoring Sensor Fire Smart Alarm',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Tanggal ekspor: ${_formatDateTime(DateTime.now())}'),
          pw.Text(
            'Periode: ${_reportDateRange == null ? 'Semua tanggal' : '${_dateOnly(_reportDateRange!.start)} - ${_dateOnly(_reportDateRange!.end)}'}',
          ),
          pw.Text('Filter status: $_reportStatus'),
          pw.SizedBox(height: 12),
          pw.Text(
            'Ringkasan: ${readings.length} data | Normal: $normal | Warning: $warning | Danger: $danger',
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: [
              'Waktu',
              'Suhu (°C)',
              'Kelembapan (%)',
              'Asap (ppm)',
              'Status',
            ],
            data: readings
                .map(
                  (r) => [
                    _formatDateTime(r.timestamp),
                    r.temperature.toStringAsFixed(1),
                    r.humidity.toStringAsFixed(1),
                    r.smoke.toStringAsFixed(1),
                    _statusLabel(r.status.toUpperCase()),
                  ],
                )
                .toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );
    final path = await FilePicker.saveFile(
      dialogTitle: 'Simpan laporan Fire Smart Alarm (PDF)',
      fileName: 'Laporan_Fire_Smart_Alarm.pdf',
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: await pdf.save(),
    );
    if (!mounted) return;
    if (kIsWeb || path != null) {
      await _showCenteredSuccess(context, 'File PDF berhasil disimpan.');
    }
  }
}
