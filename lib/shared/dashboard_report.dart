part of '../screens/dashboard_screen.dart';

String _dateOnly(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

class _ReportLinePainter extends CustomPainter {
  _ReportLinePainter(this.values, this.lineColor);
  final List<double> values;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.isEmpty) return;
    const pad = 10.0;
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final range = (maxValue - minValue).abs() < 0.0001
        ? 1.0
        : maxValue - minValue;
    final chartHeight = size.height - pad * 2;
    final gridPaint = Paint()
      ..color = const Color(0xFFE8DEDC)
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = pad + chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = pad + chartHeight * (1 - (values[i] - minValue) / range);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ReportLinePainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.values.length != values.length ||
      oldDelegate.values.asMap().entries.any(
        (entry) => entry.value != values[entry.key],
      );
}

class _ThresholdEditDialog extends StatefulWidget {
  const _ThresholdEditDialog({
    required this.currentSmokeWarning,
    required this.currentSmokeDanger,
    required this.currentTemperatureWarning,
    required this.currentTemperatureDanger,
    required this.accent,
  });

  final int currentSmokeWarning;
  final int currentSmokeDanger;
  final double currentTemperatureWarning;
  final double currentTemperatureDanger;
  final Color accent;

  @override
  State<_ThresholdEditDialog> createState() => _ThresholdEditDialogState();
}

class _ThresholdEditDialogState extends State<_ThresholdEditDialog> {
  late final TextEditingController _smokeWarningController;
  late final TextEditingController _smokeDangerController;
  late final TextEditingController _temperatureWarningController;
  late final TextEditingController _temperatureDangerController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _smokeWarningController = TextEditingController(
      text: '${widget.currentSmokeWarning}',
    );
    _smokeDangerController = TextEditingController(
      text: '${widget.currentSmokeDanger}',
    );
    _temperatureWarningController = TextEditingController(
      text: widget.currentTemperatureWarning.toStringAsFixed(1),
    );
    _temperatureDangerController = TextEditingController(
      text: widget.currentTemperatureDanger.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _smokeWarningController.dispose();
    _smokeDangerController.dispose();
    _temperatureWarningController.dispose();
    _temperatureDangerController.dispose();
    super.dispose();
  }

  void _submit() {
    final smokeWarning = int.tryParse(_smokeWarningController.text.trim());
    final smokeDanger = int.tryParse(_smokeDangerController.text.trim());
    final temperatureWarning = double.tryParse(
      _temperatureWarningController.text.trim().replaceAll(',', '.'),
    );
    final temperatureDanger = double.tryParse(
      _temperatureDangerController.text.trim().replaceAll(',', '.'),
    );

    if (smokeWarning == null ||
        smokeDanger == null ||
        smokeWarning < 1 ||
        smokeDanger > 4095) {
      setState(() => _errorText = 'Nilai MQ-2 harus berupa angka 1–4095.');
      return;
    }
    if (smokeWarning >= smokeDanger) {
      setState(
        () => _errorText = 'Warning MQ-2 harus lebih kecil dari Danger.',
      );
      return;
    }
    if (temperatureWarning == null ||
        temperatureDanger == null ||
        !temperatureWarning.isFinite ||
        !temperatureDanger.isFinite ||
        temperatureWarning < 0 ||
        temperatureDanger > 100) {
      setState(
        () => _errorText = 'Nilai suhu harus berada pada rentang 0–100 °C.',
      );
      return;
    }
    if (temperatureWarning >= temperatureDanger) {
      setState(
        () => _errorText = 'Warning suhu harus lebih kecil dari Danger.',
      );
      return;
    }

    Navigator.of(context).pop({
      'smokeWarning': smokeWarning,
      'smokeDanger': smokeDanger,
      'temperatureWarning': temperatureWarning,
      'temperatureDanger': temperatureDanger,
    });
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool decimal = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Threshold Sensor'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'MQ-2 • Asap/Gas',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            _field(_smokeWarningController, 'Batas Warning (ppm)'),
            const SizedBox(height: 10),
            _field(_smokeDangerController, 'Batas Danger (ppm)'),
            const SizedBox(height: 18),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'DHT22 • Suhu',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            _field(
              _temperatureWarningController,
              'Batas Warning (°C)',
              decimal: true,
            ),
            const SizedBox(height: 10),
            _field(
              _temperatureDangerController,
              'Batas Danger (°C)',
              decimal: true,
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: widget.accent),
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
