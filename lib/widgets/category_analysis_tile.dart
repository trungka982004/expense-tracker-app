import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import '../models/category.dart';
import '../utils/currency_provider.dart';
import 'package:provider/provider.dart';

class CategoryAnalysisTile extends StatelessWidget {
  final Category? category;
  final double amountSpent;
  final double percentage;

  const CategoryAnalysisTile({
    super.key,
    required this.category,
    required this.amountSpent,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
    final Color progressColor = _getProgressColor(percentage);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.cardColor.withOpacity(0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(category?.icon ?? Icons.label, color: theme.textTheme.bodyMedium?.color, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    category?.name ?? 'Uncategorized',
                    style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              Text(
                '${currencyProvider.currencySymbol}${NumberFormat.currency(symbol: '', decimalDigits: 2).format(currencyProvider.convert(amountSpent))}',
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearPercentIndicator(
            lineHeight: 8.0,
            percent: percentage.clamp(0, 1),
            backgroundColor: Colors.grey.withOpacity(0.3),
            progressColor: progressColor,
            barRadius: const Radius.circular(4),
            trailing: Text(
              '${(percentage * 100).toStringAsFixed(1)}%',
              style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Color _getProgressColor(double percentage) {
    if (percentage > 0.8) return Colors.redAccent;
    if (percentage > 0.5) return Colors.orangeAccent;
    return Colors.greenAccent;
  }
} 