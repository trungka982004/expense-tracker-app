import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:ui';
import '../viewmodels/analysis_viewmodel.dart' as avm;
import '../widgets/analysis_chart.dart';
import '../widgets/suggestion_card.dart';
import '../widgets/category_analysis_tile.dart';
import 'package:expense_tracker_aapp/utils/currency_provider.dart';
import 'package:toggle_switch/toggle_switch.dart';

class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => avm.AnalysisViewModel(),
      child: Consumer<avm.AnalysisViewModel>(
        builder: (context, viewModel, child) {
          final theme = Theme.of(context);
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  const SizedBox(height: kToolbarHeight), // Padding for AppBar
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                    child: ToggleSwitch(
                      minWidth: 150.0,
                      initialLabelIndex: viewModel.selectedType.index,
                      cornerRadius: 20.0,
                      activeFgColor: theme.colorScheme.onPrimary,
                      inactiveBgColor: theme.colorScheme.surface.withOpacity(0.2),
                      inactiveFgColor: theme.colorScheme.onSurface,
                      totalSwitches: 2,
                      labels: const ['Expense', 'Income'],
                      activeBgColors: [[theme.colorScheme.primary], [Colors.green[600]!]],
                      onToggle: (index) {
                        viewModel.changeType(index == 0 ? avm.AnalysisType.expense : avm.AnalysisType.income);
                      },
                    ),
                  ),
                  Expanded(
                    child: viewModel.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : viewModel.error != null
                            ? Center(child: Text(viewModel.error!, style: GoogleFonts.poppins(color: Colors.red)))
                            : RefreshIndicator(
                                onRefresh: viewModel.fetchDataAndAnalyze,
                                child: ListView(
                                  padding: const EdgeInsets.all(16.0),
                                  children: [
                                    _buildHeader(context, viewModel),
                                    const SizedBox(height: 24),
                                    _buildChartSection(context, viewModel),
                                    const SizedBox(height: 24),
                                    _buildCategoryList(context, viewModel),
                                    const SizedBox(height: 24),
                                    if (viewModel.suggestions.isNotEmpty)
                                      _buildSuggestionsSection(context, viewModel),
                                  ],
                                ),
                              ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, avm.AnalysisViewModel viewModel) {
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
    final total = currencyProvider.convert(viewModel.totalCurrentMonth);
    final lastMonthTotal = currencyProvider.convert(viewModel.totalLastMonth);
    double change = 0;
    if (lastMonthTotal > 0) {
      change = ((total - lastMonthTotal) / lastMonthTotal) * 100;
    }
    final isExpense = viewModel.selectedType == avm.AnalysisType.expense;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor.withOpacity(0.4),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => viewModel.changeMonth(false),
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(viewModel.selectedDate),
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () {
                      if (viewModel.selectedDate.month < DateTime.now().month || viewModel.selectedDate.year < DateTime.now().year) {
                         viewModel.changeMonth(true);
                      }
                    },
                     color: (viewModel.selectedDate.month < DateTime.now().month || viewModel.selectedDate.year < DateTime.now().year)
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Total ${isExpense ? 'Spending' : 'Income'}',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${currencyProvider.currencySymbol}${NumberFormat.currency(symbol: '', decimalDigits: 2).format(total)}',
                style: GoogleFonts.poppins(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    change >= 0 ? (isExpense ? Icons.arrow_upward : Icons.arrow_downward) : (isExpense ? Icons.arrow_downward : Icons.arrow_upward),
                    color: change >= 0 ? (isExpense ? Colors.red : Colors.green) : (isExpense ? Colors.green : Colors.red),
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${change.toStringAsFixed(1)}% from last month',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: change >= 0 ? (isExpense ? Colors.red : Colors.green) : (isExpense ? Colors.green : Colors.red),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartSection(BuildContext context, avm.AnalysisViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
            'By Category',
            style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: AnalysisChart(spendingData: viewModel.spendingByCategoryCurrentMonth),
        ),
      ],
    );
  }

  Widget _buildCategoryList(BuildContext context, avm.AnalysisViewModel viewModel) {
    final categories = viewModel.spendingByCategoryCurrentMonth.keys.toList();
    if (categories.isEmpty) return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32.0),
        child: Text(
          "No ${viewModel.selectedType == avm.AnalysisType.expense ? 'expense' : 'income'} data for this month.",
          style: GoogleFonts.poppins(fontSize: 16, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Details', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final categoryName = categories[index];
            final category = viewModel.getCategoryByName(categoryName);
            final amount = viewModel.spendingByCategoryCurrentMonth[categoryName]!;
            final percentage = viewModel.getSpendingPercentage(categoryName);
            return CategoryAnalysisTile(
              category: category,
              amountSpent: amount,
              percentage: percentage,
            );
          },
          separatorBuilder: (_, __) => const SizedBox(height: 8),
        ),
      ],
    );
  }

  Widget _buildSuggestionsSection(BuildContext context, avm.AnalysisViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Smart Suggestions', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 12),
        ...viewModel.suggestions.map((s) => Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: SuggestionCard(suggestion: s),
        )),
      ],
    );
  }
}