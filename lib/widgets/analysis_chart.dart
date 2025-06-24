import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';

class AnalysisChart extends StatelessWidget {
  final Map<String, double> spendingData;
  const AnalysisChart({super.key, required this.spendingData});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final List<Color> chartColors = [
      Colors.blue[400]!,
      Colors.green[400]!,
      Colors.orange[400]!,
      Colors.purple[400]!,
      Colors.red[400]!,
      Colors.teal[400]!,
      Colors.pink[400]!,
      Colors.indigo[400]!,
    ];

    if (spendingData.isEmpty) {
      return Center(
        child: Text(
          "No spending data for this month.",
          style: GoogleFonts.poppins(fontSize: 16, color: theme.textTheme.bodyMedium?.color),
        ),
      );
    }

    final pieChartSections = List.generate(spendingData.length, (index) {
      final entry = spendingData.entries.elementAt(index);
      final isTouched = index == -1; // Placeholder for touch interaction
      final fontSize = isTouched ? 18.0 : 14.0;
      final radius = isTouched ? 60.0 : 50.0;
      final color = chartColors[index % chartColors.length];
      
      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '${(entry.value / spendingData.values.reduce((a, b) => a + b) * 100).toStringAsFixed(0)}%',
        radius: radius,
        titleStyle: GoogleFonts.poppins(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          shadows: [Shadow(color: Colors.black.withOpacity(0.5), blurRadius: 2)],
        ),
      );
    });

    return PieChart(
      PieChartData(
        sections: pieChartSections,
        sectionsSpace: 2,
        centerSpaceRadius: 40,
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, pieTouchResponse) {
            // Add touch interaction logic here if needed
          },
        ),
      ),
    );
  }
} 