import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;

class LightweightPieChart extends StatelessWidget {
  final Map<String, double> data;
  final double size;
  final List<Color> colors;
  final bool showLabels;
  final bool showPercentages;

  const LightweightPieChart({
    super.key,
    required this.data,
    this.size = 200,
    this.colors = const [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
    ],
    this.showLabels = true,
    this.showPercentages = true,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.pie_chart_outline,
                size: size * 0.3,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey[400]
                    : Colors.grey[600],
              ),
              const SizedBox(height: 8),
              Text(
                'No data available',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white70
                      : Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final total = data.values.fold(0.0, (sum, value) => sum + value);
    if (total == 0) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            'No data',
            style: GoogleFonts.poppins(
              fontSize: 16,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white70
                  : Colors.grey[700],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: PieChartPainter(
          data: data,
          colors: colors,
          total: total,
        ),
        child: showLabels ? _buildLabels(context) : null,
      ),
    );
  }

  Widget _buildLabels(BuildContext context) {
    final total = data.values.fold(0.0, (sum, value) => sum + value);
    final entries = data.entries.toList();
    
    return Stack(
      children: List.generate(entries.length, (index) {
        final entry = entries[index];
        final percentage = (entry.value / total) * 100;
        final angle = _calculateAngle(index, entries, total);
        
        // Calculate position for label
        final radius = size * 0.35;
        final x = radius * math.cos(angle);
        final y = radius * math.sin(angle);
        
        return Positioned(
          left: (size / 2) + x - 30,
          top: (size / 2) + y - 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor.withOpacity(0.9),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.key,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: colors[index % colors.length],
                  ),
                ),
                if (showPercentages)
                  Text(
                    '${percentage.toStringAsFixed(1)}%',
                    style: GoogleFonts.poppins(
                      fontSize: 8,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white70
                          : Colors.grey[700],
                    ),
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }

  double _calculateAngle(int index, List<MapEntry<String, double>> entries, double total) {
    double cumulativeAngle = 0;
    for (int i = 0; i < index; i++) {
      cumulativeAngle += (entries[i].value / total) * 2 * math.pi;
    }
    cumulativeAngle += (entries[index].value / total) * math.pi;
    return cumulativeAngle;
  }
}

class PieChartPainter extends CustomPainter {
  final Map<String, double> data;
  final List<Color> colors;
  final double total;

  PieChartPainter({
    required this.data,
    required this.colors,
    required this.total,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    
    double startAngle = -math.pi / 2; // Start from top
    
    final entries = data.entries.toList();
    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final sweepAngle = (entry.value / total) * 2 * math.pi;
      
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.fill;
      
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );
      
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
} 