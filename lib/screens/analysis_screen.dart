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
import '../widgets/custom_app_bar.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  int _selectedIndex = 3; // 0: Dashboard, 1: Transactions, 2: Budgets, 3: Analysis, 4: Settings
  final List<String> _titles = ['Dashboard', 'Transactions', 'Budgets', 'Analysis', 'Settings'];

  void _onNavTap(int index) {
    if (index == 3) return; // Already on Analysis
    // Navigation logic: replace with your navigation method
    switch (index) {
      case 0:
        Navigator.pushReplacementNamed(context, '/dashboard');
        break;
      case 1:
        Navigator.pushReplacementNamed(context, '/transactions');
        break;
      case 2:
        Navigator.pushReplacementNamed(context, '/budgets');
        break;
      case 4:
        Navigator.pushReplacementNamed(context, '/settings');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(
        title: 'Analysis',
        backgroundColor: Colors.transparent,
        showBack: true,
      ),
      body: Stack(
        children: [
          // Frosted glass blue gradient background layer
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.zero,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: theme.brightness == Brightness.dark
                          ? [Color(0xFF101A30), Colors.blue[900]!, Colors.blue[700]!]
                          : [Colors.blue[100]!.withOpacity(0.7), Colors.blue[300]!.withOpacity(0.7), Colors.white.withOpacity(0.7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Main content
          SafeArea(
            bottom: false,
            child: Center(
              child: Container(
                constraints: BoxConstraints(maxWidth: 600),
                child: Column(
                  children: [
                    const SizedBox(height: kToolbarHeight), // Padding for AppBar
                    Expanded(
                      child: ChangeNotifierProvider(
                        create: (_) => avm.AnalysisViewModel(),
                        child: Consumer<avm.AnalysisViewModel>(
                          builder: (context, viewModel, child) {
                            return viewModel.isLoading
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
                                            const SizedBox(height: 100),
                                          ],
                                        ),
                                      );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  Widget _buildBottomNavBar(BuildContext context) {
    final theme = Theme.of(context);
    double barHeight = 56.0;
    double iconSize = 20.0;
    double fontSize = 10.0;
    return SizedBox(
      height: barHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: theme.brightness == Brightness.dark
                          ? [Color(0x66101A30), Colors.blue[900]!.withOpacity(0.7), Colors.blue[700]!.withOpacity(0.7)]
                          : [Colors.blue[100]!.withOpacity(0.7), Colors.blue[300]!.withOpacity(0.7), Colors.white.withOpacity(0.7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.07),
                        blurRadius: 12,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            bottom: false,
            child: Container(
              height: barHeight,
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Row(
                children: <Widget>[
                  Expanded(child: _buildNavigationItem(context, 0, Icons.home, 'Home', iconSize, fontSize)),
                  Expanded(child: _buildNavigationItem(context, 1, Icons.checklist, 'Transactions', iconSize, fontSize)),
                  const SizedBox(width: 32),
                  Expanded(child: _buildNavigationItem(context, 2, Icons.account_balance, 'Budget', iconSize, fontSize)),
                  Expanded(child: _buildNavigationItem(context, 4, Icons.settings, 'Settings', iconSize, fontSize)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationItem(BuildContext context, int index, IconData icon, String label, double iconSize, double fontSize) {
    final isSelected = _selectedIndex == index;
    final selectedColor = Theme.of(context).colorScheme.primary;
    final unselectedColor = Theme.of(context).colorScheme.onSurface.withOpacity(0.6);

    return InkWell(
      onTap: () => _onNavTap(index),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: isSelected ? 6 : 4),
        decoration: BoxDecoration(
          color: isSelected ? selectedColor.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  color: isSelected ? selectedColor : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                padding: EdgeInsets.all(isSelected ? 8 : 4),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : unselectedColor,
                  size: isSelected ? iconSize + 6 : iconSize,
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: GoogleFonts.poppins(
                  color: isSelected ? selectedColor : unselectedColor,
                  fontSize: isSelected ? fontSize + 2 : fontSize,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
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