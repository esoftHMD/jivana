import 'dart:math';
import 'package:flutter/material.dart';
import 'api_service.dart';

class TrafficChartWidget extends StatefulWidget {
  final String vlan;
  final int routerId;

  const TrafficChartWidget({
    super.key,
    required this.vlan,
    this.routerId = 0,
  });

  @override
  State<TrafficChartWidget> createState() => _TrafficChartWidgetState();
}

class _TrafficChartWidgetState extends State<TrafficChartWidget> {
  String _selectedRange = '1h';
  bool _loading = true;
  int _peakRx = 0;
  int _peakTx = 0;
  List<Map<String, dynamic>> _points = List<Map<String, dynamic>>.empty();

  final Map<String, String> _ranges = {
    '1h': '1 Jam',
    '6h': '6 Jam',
    '24h': '24 Jam',
    '7d': '7 Hari',
  };

  @override
  void initState() {
    super.initState();
    _loadChart();
  }

  Future<void> _loadChart() async {
    setState(() => _loading = true);
    final res = await ApiService.getGrafik(
      vlan: widget.vlan,
      routerId: widget.routerId,
      range: _selectedRange,
    );
    if (!mounted) return;
    if (res['status'] == 'success') {
      final rawPts = res['points'] as List<dynamic>? ?? List<dynamic>.empty();
      setState(() {
        _peakRx = (res['peak_rx'] as num?)?.toInt() ?? 0;
        _peakTx = (res['peak_tx'] as num?)?.toInt() ?? 0;
        _points = rawPts.map((e) => e as Map<String, dynamic>).toList();
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  String _formatBps(int bps) {
    if (bps >= 1000000000) return '${(bps / 1000000000).toStringAsFixed(2)} Gbps';
    if (bps >= 1000000) return '${(bps / 1000000).toStringAsFixed(2)} Mbps';
    if (bps >= 1000) return '${(bps / 1000).toStringAsFixed(1)} Kbps';
    return '$bps bps';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE8F2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Pemilih Rentang Waktu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'GRAFIK RIWAYAT TRAFIK',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1A4365)),
              ),
              Row(
                children: _ranges.entries.map((entry) {
                  final isSel = _selectedRange == entry.key;
                  return Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        if (!isSel) {
                          _selectedRange = entry.key;
                          _loadChart();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFF6EA7D4) : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: isSel ? const Color(0xFF6EA7D4) : const Color(0xFFDCE8F2)),
                        ),
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: isSel ? Colors.white : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Peak RX & TX
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF3F7EB3), shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text('Peak RX: ${_formatBps(_peakRx)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF3F7EB3))),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: Colors.green.shade600, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text('Peak TX: ${_formatBps(_peakTx)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.green.shade700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Area Kanvas Grafik
          Container(
            height: 145,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFDCE8F2)),
            ),
            child: _loading
                ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Color(0xFF6EA7D4))))
                : _points.length < 2
                    ? const Center(child: Text('Belum cukup data riwayat grafik.', style: TextStyle(fontSize: 12, color: Colors.grey)))
                    : Column(
                        children: [
                          Expanded(
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: _TrafficLinePainter(points: _points),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_points.first['label']?.toString() ?? '', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              Text(_points[_points.length ~/ 2]['label']?.toString() ?? '', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              Text(_points.last['label']?.toString() ?? '', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                            ],
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _TrafficLinePainter extends CustomPainter {
  final List<Map<String, dynamic>> points;

  _TrafficLinePainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    double maxVal = 1000;
    for (final p in points) {
      final rx = (p['rx_bps'] as num?)?.toDouble() ?? 0;
      final tx = (p['tx_bps'] as num?)?.toDouble() ?? 0;
      maxVal = max(maxVal, max(rx, tx));
    }

    // Garis bantu horizontal tipis
    final gridPaint = Paint()
      ..color = const Color(0xFFEEF6FC)
      ..strokeWidth = 1;
    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    _drawSeries(canvas, size, 'rx_bps', maxVal, const Color(0xFF3F7EB3), true);
    _drawSeries(canvas, size, 'tx_bps', maxVal, Colors.green.shade600, false);
  }

  void _drawSeries(Canvas canvas, Size size, String key, double maxVal, Color color, bool fillArea) {
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    final areaPath = Path();
    final dx = size.width / (points.length - 1);

    for (int i = 0; i < points.length; i++) {
      final val = (points[i][key] as num?)?.toDouble() ?? 0;
      final x = i * dx;
      final y = size.height - ((val / maxVal) * (size.height - 6)) - 3;

      if (i == 0) {
        path.moveTo(x, y);
        areaPath.moveTo(x, size.height);
        areaPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        areaPath.lineTo(x, y);
      }
    }

    if (fillArea) {
      areaPath.lineTo(size.width, size.height);
      areaPath.close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withOpacity(0.22), color.withOpacity(0.01)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill;
      canvas.drawPath(areaPath, fillPaint);
    }

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _TrafficLinePainter oldDelegate) => oldDelegate.points != points;
}
