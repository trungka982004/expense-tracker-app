import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:expense_tracker_aapp/services/firebase_service.dart';
import 'package:expense_tracker_aapp/models/expense_transaction.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker_aapp/screens/transactions_screen.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/utils/currency_provider.dart';
import 'package:expense_tracker_aapp/models/category.dart';
import 'package:expense_tracker_aapp/utils/image_utils.dart';
import 'package:expense_tracker_aapp/widgets/custom_app_bar.dart';
import 'package:expense_tracker_aapp/screens/add_transaction_screen.dart';
import 'package:expense_tracker_aapp/screens/categories_manage_screen.dart';
import 'package:expense_tracker_aapp/screens/settings_screen.dart';
import 'package:expense_tracker_aapp/screens/budget_screen.dart';
import 'package:expense_tracker_aapp/screens/analysis_screen.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'dart:ui';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  late DateTime _selectedDate;
  String _selectedMonth = '';
  late Stream<List<ExpenseTransaction>> _transactionsStream;
  String? _avatarUrl;
  bool _isLoadingAvatar = true;
  User? _currentUser;

  // Consistent spacing constants
  static const double _horizontalPadding = 16.0;
  static const double _verticalSpacing = 16.0;
  static const double _cardBorderRadius = 12.0;
  static const double _cardElevation = 4.0;

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    _setupAvatarListener();
    _selectedDate = DateTime.now();
    _selectedMonth = DateFormat('MMMM yyyy').format(_selectedDate);
    _transactionsStream = _firebaseService.getTransactionsForMonth(
      DateTime(_selectedDate.year, _selectedDate.month, 1),
    );
  }

  void _setupAvatarListener() {
    if (_currentUser != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.uid)
          .snapshots()
          .listen((snapshot) {
        if (snapshot.exists && mounted) {
          setState(() {
            _avatarUrl = snapshot.data()?['avatarUrl'];
            _isLoadingAvatar = false;
          });
        } else if (mounted) {
          setState(() {
            _isLoadingAvatar = false;
          });
        }
      });
    } else if (mounted) {
      setState(() {
        _isLoadingAvatar = false;
      });
    }
  }

  Future<void> _selectMonth(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.blue[600]!,
              onPrimary: Colors.white,
              onSurface: Colors.blue[800]!,
              surface: Colors.white,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.blue[600],
                textStyle: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            dialogTheme: DialogThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 8,
            ),
            textTheme: TextTheme(
              titleLarge: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue[800],
              ),
              bodyLarge: GoogleFonts.poppins(
                fontSize: 16,
                color: Colors.blue[800],
              ),
              bodyMedium: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.blue[800],
              ),
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: Color.fromRGBO(227, 242, 253, 1),
              headerForegroundColor: Colors.blue[800],
              dayStyle: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.blue[800],
              ),
              yearStyle: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.blue[800],
              ),
              weekdayStyle: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.blue[600],
              ),
              dayBackgroundColor: MaterialStateProperty.resolveWith<Color?>(
                (Set<MaterialState> states) {
                  if (states.contains(MaterialState.selected)) {
                    return Colors.blue[600];
                  }
                  return Colors.transparent;
                },
              ),
              dayForegroundColor: MaterialStateProperty.resolveWith<Color?>(
                (Set<MaterialState> states) {
                  if (states.contains(MaterialState.selected)) {
                    return Colors.white;
                  }
                  return Colors.blue[800];
                },
              ),
              yearBackgroundColor: MaterialStateProperty.all(Colors.transparent),
              yearForegroundColor: MaterialStateProperty.all(Colors.blue[800]),
              headerHelpStyle: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.blue[600],
              ),
              headerHeadlineStyle: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue[800],
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedMonth = DateFormat('MMMM yyyy').format(_selectedDate);
        _transactionsStream = _firebaseService.getTransactionsForMonth(
          DateTime(_selectedDate.year, _selectedDate.month, 1),
        );
      });
    }
  }

  Widget _buildPieChart(List<ExpenseTransaction> transactions) {
    double totalIncome = 0;
    double totalExpenses = 0;

    for (var transaction in transactions) {
      if (transaction.type == 'Income') {
        totalIncome += transaction.amount;
      } else if (transaction.type == 'Expense') {
        totalExpenses += transaction.amount;
      }
    }

    if (totalIncome == 0 && totalExpenses == 0) {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline, color: Colors.grey[600], size: 50),
            const SizedBox(height: 10),
            Text(
              'no_transactions_for_this_month_yet',
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[700]),
            ),
          ],
        ),
      );
    }

    List<PieChartSectionData> sections = [];

    if (totalIncome > 0) {
      sections.add(
        PieChartSectionData(
          color: Colors.green[400]!,
          value: totalIncome,
          title: 'Income\n${((totalIncome / (totalIncome + totalExpenses)) * 100).toStringAsFixed(1)}%',
          radius: 80,
          titleStyle: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }

    if (totalExpenses > 0) {
      sections.add(
        PieChartSectionData(
          color: Colors.red[400]!,
          value: totalExpenses,
          title: 'Expense\n${((totalExpenses / (totalIncome + totalExpenses)) * 100).toStringAsFixed(1)}%',
          radius: 80,
          titleStyle: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        double chartSize;
        if (constraints.maxWidth > 900) {
          chartSize = 350;
        } else if (constraints.maxWidth > 600) {
          chartSize = 300;
        } else if (constraints.maxWidth > 400) {
          chartSize = constraints.maxWidth * 0.7;
        } else {
          chartSize = constraints.maxWidth * 0.8;
        }
        
        chartSize = chartSize.clamp(200.0, 400.0);
        
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: chartSize,
              maxWidth: chartSize,
            ),
            child: PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: chartSize * 0.2,
                sectionsSpace: 2,
                pieTouchData: PieTouchData(
                  touchCallback: (FlTouchEvent event, pieTouchResponse) {
                    setState(() {
                      if (!event.isInterestedForInteractions ||
                          pieTouchResponse == null ||
                          pieTouchResponse.touchedSection == null) {
                        return;
                      }
                    });
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Define shortcut items
  List<Map<String, dynamic>> _getShortcuts() {
    return [
      {
        'title': 'Transactions',
        'icon': Icons.receipt_long,
        'screen': const TransactionsScreen(),
      },
      {
        'title': 'Add Transaction',
        'icon': Icons.add_circle,
        'screen': const AddTransactionScreen(),
      },
      {
        'title': 'Categories',
        'icon': Icons.category,
        'screen': const CategoriesManageScreen(),
      },
      {
        'title': 'Settings',
        'icon': Icons.settings,
        'screen': const SettingsScreen(),
      },
      {
        'title': 'Budget',
        'icon': Icons.account_balance,
        'screen': const BudgetScreen(),
      },
      {
        'title': 'Analysis',
        'icon': Icons.analytics,
        'screen': const AnalysisScreen(),
      },
    ];
  }

  // Build shortcut card widget
  Widget _buildShortcutCard(String title, IconData icon, Widget screen, double cardWidth) {
    double iconSize = cardWidth > 100 ? 32.0 : 24.0;
    double fontSize = cardWidth > 100 ? 14.0 : 12.0;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => screen),
        );
      },
      borderRadius: BorderRadius.circular(_cardBorderRadius),
      child: Card(
        elevation: _cardElevation,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardBorderRadius),
        ),
        color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.95),
        child: SizedBox(
          width: cardWidth,
          height: cardWidth * 1.2, // Slightly taller to accommodate text
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: iconSize,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).textTheme.titleMedium?.color,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: theme.brightness == Brightness.dark
                ? [Color(0xFF101A30), Colors.blue[900]!, Colors.blue[700]!]
                : [Colors.blue[100]!, Colors.blue[300]!, Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: StreamBuilder<List<ExpenseTransaction>>(
          stream: _transactionsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.info_outline, color: Theme.of(context).iconTheme.color, size: 50),
                    const SizedBox(height: 10),
                    Text(
                      'no_transactions_found_for_this_month',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    ),
                  ],
                ),
              );
            } else {
              final transactions = snapshot.data!;
              double totalIncome = 0;
              double totalExpenses = 0;

              for (var transaction in transactions) {
                if (transaction.type == 'Income') {
                  totalIncome += transaction.amount;
                } else {
                  totalExpenses += transaction.amount;
                }
              }

              final balance = totalIncome - totalExpenses;

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(_horizontalPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Month selector card
                          Card(
                            elevation: _cardElevation,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(_cardBorderRadius),
                            ),
                            color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.95),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Current Month: $_selectedMonth',
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).textTheme.titleLarge?.color,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.primary),
                                    onPressed: () => _selectMonth(context),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: _verticalSpacing),

                          // Summary cards
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _buildSummaryCard(
                                        'income',
                                        totalIncome,
                                        Colors.green[600]!,
                                        Icons.arrow_upward,
                                        constraints.maxWidth,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: _buildSummaryCard(
                                        'expenses',
                                        totalExpenses,
                                        Colors.red[600]!,
                                        Icons.arrow_downward,
                                        constraints.maxWidth,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: _buildSummaryCard(
                                        'balance',
                                        balance,
                                        Colors.orange[700]!,
                                        Icons.account_balance_wallet,
                                        constraints.maxWidth,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: _verticalSpacing),

                          // Pie chart card
                          _buildBudgetCardSection(context),
                          const SizedBox(height: _verticalSpacing),

                          // Shortcuts section
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(_cardBorderRadius),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: Theme.of(context).brightness == Brightness.dark
                                            ? [Color(0x66101A30), Colors.blue[900]!.withOpacity(0.7), Colors.blue[700]!.withOpacity(0.7)]
                                            : [Colors.blue[100]!.withOpacity(0.7), Colors.blue[300]!.withOpacity(0.7), Colors.white.withOpacity(0.7)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(_cardBorderRadius),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.07),
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    width: double.infinity,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Quick Access',
                                      style: GoogleFonts.poppins(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.titleLarge?.color,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    LayoutBuilder(
                                      builder: (context, constraints) {
                                        // Calculate card width for 3 cards in a row
                                        double availableWidth = constraints.maxWidth - 2 * _horizontalPadding;
                                        double cardWidth = (availableWidth - 32) / 3; // 32 for spacing between 3 cards
                                        return Column(
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                              children: [
                                                _buildShortcutCard(
                                                  _getShortcuts()[0]['title'],
                                                  _getShortcuts()[0]['icon'],
                                                  _getShortcuts()[0]['screen'],
                                                  cardWidth,
                                                ),
                                                _buildShortcutCard(
                                                  _getShortcuts()[1]['title'],
                                                  _getShortcuts()[1]['icon'],
                                                  _getShortcuts()[1]['screen'],
                                                  cardWidth,
                                                ),
                                                _buildShortcutCard(
                                                  _getShortcuts()[2]['title'],
                                                  _getShortcuts()[2]['icon'],
                                                  _getShortcuts()[2]['screen'],
                                                  cardWidth,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 16),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                              children: [
                                                _buildShortcutCard(
                                                  _getShortcuts()[3]['title'],
                                                  _getShortcuts()[3]['icon'],
                                                  _getShortcuts()[3]['screen'],
                                                  cardWidth,
                                                ),
                                                _buildShortcutCard(
                                                  _getShortcuts()[4]['title'],
                                                  _getShortcuts()[4]['icon'],
                                                  _getShortcuts()[4]['screen'],
                                                  cardWidth,
                                                ),
                                                _buildShortcutCard(
                                                  _getShortcuts()[5]['title'],
                                                  _getShortcuts()[5]['icon'],
                                                  _getShortcuts()[5]['screen'],
                                                  cardWidth,
                                                ),
                                              ],
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: _verticalSpacing),

                          // Recent transactions header
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Recent Transactions',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.titleLarge?.color,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => const TransactionsScreen()),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  'See all',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final transaction = transactions[index];
                        final currencyProvider = Provider.of<CurrencyProvider>(context);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(_cardBorderRadius),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: Theme.of(context).brightness == Brightness.dark
                                            ? [Color(0x66101A30), Colors.blue[900]!.withOpacity(0.7), Colors.blue[700]!.withOpacity(0.7)]
                                            : [Colors.blue[100]!.withOpacity(0.7), Colors.blue[300]!.withOpacity(0.7), Colors.white.withOpacity(0.7)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(_cardBorderRadius),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.07),
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    width: double.infinity,
                                    height: null,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    if (constraints.maxWidth > 600) {
                                      return Row(
                                        children: [
                                          Container(
                                            width: 50,
                                            height: 50,
                                            decoration: BoxDecoration(
                                              color: transaction.type == 'Income' ? Theme.of(context).colorScheme.secondary.withOpacity(0.2) : Theme.of(context).colorScheme.error.withOpacity(0.2),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              transaction.type == 'Income' ? Icons.arrow_upward : Icons.arrow_downward,
                                              color: transaction.type == 'Income'
                                                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.green[400] : Colors.green[700])
                                                  : (Theme.of(context).brightness == Brightness.dark ? Colors.red[400] : Colors.red[700]),
                                              size: 24,
                                            ),
                                          ),
                                          const SizedBox(width: 20),
                                          Expanded(
                                            flex: 2,
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  transaction.description,
                                                  style: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: constraints.maxWidth > 600 ? 18 : 16,
                                                    color: Theme.of(context).brightness == Brightness.dark ? Theme.of(context).textTheme.titleMedium?.color : Colors.black87,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  DateFormat('dd MMMM yyyy').format(transaction.date),
                                                  style: GoogleFonts.poppins(
                                                    fontSize: constraints.maxWidth > 600 ? 14 : 12,
                                                    color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[300] : Colors.grey[700],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            flex: 1,
                                            child: Text(
                                              transaction.category,
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                color: Theme.of(context).brightness == Brightness.dark ? Theme.of(context).textTheme.bodyMedium?.color : Colors.blueGrey[700],
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                          Text(
                                            '${transaction.type == 'Income' ? '+' : '-'} ${currencyProvider.currencySymbol}${currencyProvider.convert(transaction.amount).toStringAsFixed(0)}',
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.w600,
                                              fontSize: constraints.maxWidth > 600 ? 18 : 16,
                                              color: transaction.type == 'Income'
                                                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.green[400] : Colors.green[700])
                                                  : (Theme.of(context).brightness == Brightness.dark ? Colors.red[400] : Colors.red[700]),
                                            ),
                                          ),
                                        ],
                                      );
                                    } else {
                                      return Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: transaction.type == 'Income' ? Theme.of(context).colorScheme.secondary.withOpacity(0.2) : Theme.of(context).colorScheme.error.withOpacity(0.2),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              transaction.type == 'Income' ? Icons.arrow_upward : Icons.arrow_downward,
                                              color: transaction.type == 'Income'
                                                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.green[400] : Colors.green[700])
                                                  : (Theme.of(context).brightness == Brightness.dark ? Colors.red[400] : Colors.red[700]),
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  transaction.description,
                                                  style: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: constraints.maxWidth > 600 ? 18 : 16,
                                                    color: Theme.of(context).brightness == Brightness.dark ? Theme.of(context).textTheme.titleMedium?.color : Colors.black87,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  DateFormat('dd MMMM yyyy').format(transaction.date),
                                                  style: GoogleFonts.poppins(
                                                    fontSize: constraints.maxWidth > 600 ? 14 : 12,
                                                    color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[300] : Colors.grey[700],
                                                  ),
                                                ),
                                                Text(
                                                  transaction.category,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 14,
                                                    color: Theme.of(context).brightness == Brightness.dark ? Theme.of(context).textTheme.bodyMedium?.color : Colors.blueGrey[700],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '${transaction.type == 'Income' ? '+' : '-'} ${currencyProvider.currencySymbol}${currencyProvider.convert(transaction.amount).toStringAsFixed(0)}',
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.w600,
                                              fontSize: constraints.maxWidth > 600 ? 18 : 16,
                                              color: transaction.type == 'Income'
                                                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.green[400] : Colors.green[700])
                                                  : (Theme.of(context).brightness == Brightness.dark ? Colors.red[400] : Colors.red[700]),
                                            ),
                                          ),
                                        ],
                                      );
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      childCount: transactions.take(5).length,
                    ),
                  ),
                ],
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String key, double amount, Color color, IconData icon, double maxWidth) {
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    
    double cardWidth;
    double fontSize;
    double iconSize;
    
    if (maxWidth > 900) {
      cardWidth = 200;
      fontSize = 20;
      iconSize = 32;
    } else if (maxWidth > 600) {
      cardWidth = 180;
      fontSize = 18;
      iconSize = 28;
    } else if (maxWidth > 400) {
      cardWidth = (maxWidth - 48) / 3;
      fontSize = 16;
      iconSize = 24;
    } else {
      cardWidth = maxWidth - 32;
      fontSize = 16;
      iconSize = 24;
    }

    Color cardColor = Theme.of(context).cardColor;
    Color borderColor = color;
    Color iconColor = color;
    if (key == 'income') {
      cardColor = Colors.green[600]!;
      borderColor = Colors.green[600]!;
      iconColor = Colors.white;
    } else if (key == 'expenses') {
      cardColor = Colors.red[600]!;
      borderColor = Colors.red[600]!;
      iconColor = Colors.white;
    } else if (key == 'balance') {
      cardColor = Colors.orange[700]!;
      borderColor = Colors.orange[700]!;
      iconColor = Colors.white;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1),
      duration: Duration(milliseconds: 600 + (key == 'income' ? 0 : key == 'expenses' ? 100 : 200)),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: SizedBox(
            width: cardWidth,
            child: Card(
              color: cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_cardBorderRadius),
                side: BorderSide(color: borderColor, width: 2),
              ),
              elevation: _cardElevation,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(icon, color: iconColor, size: iconSize),
                    const SizedBox(height: 8),
                    Text(
                      key.toUpperCase(),
                      style: GoogleFonts.poppins(
                        fontSize: fontSize * 0.8,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${currencyProvider.currencySymbol}${currencyProvider.convert(amount).toStringAsFixed(2)}',
                        style: GoogleFonts.poppins(
                          fontSize: fontSize,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBudgetCardSection(BuildContext context) {
    final theme = Theme.of(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
    final PageController _pageController = PageController();
    return StreamBuilder<List<Category>>(
      stream: _firebaseService.getCategories(),
      builder: (context, catSnapshot) {
        if (catSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (catSnapshot.hasError) {
          return Center(child: Text('Error: ${catSnapshot.error}'));
        }
        final allBudgets = (catSnapshot.data ?? []).where((c) => c.limit != null).toList();
        if (allBudgets.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Center(child: Text('No budgets set. Create a new budget!', style: GoogleFonts.poppins(fontSize: 16))),
          );
        }
        return StreamBuilder<List<ExpenseTransaction>>(
          stream: _firebaseService.getTransactions(),
          builder: (context, txSnapshot) {
            if (txSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (txSnapshot.hasError) {
              return Center(child: Text('Error: ${txSnapshot.error}'));
            }
            final transactions = txSnapshot.data ?? [];
            final now = DateTime.now();
            // Calculate spent for each budget (this month only)
            List<Map<String, dynamic>> budgetWithSpent = allBudgets.map((cat) {
              final spent = transactions
                  .where((tx) =>
                      tx.category == cat.name &&
                      tx.type == cat.type &&
                      tx.date.year == now.year &&
                      tx.date.month == now.month)
                  .fold(0.0, (sum, tx) => sum + tx.amount);
              final percent = cat.limit! > 0 ? spent / cat.limit! : 0.0;
              return {
                'category': cat,
                'spent': spent,
                'percent': percent,
              };
            }).toList();
            // Split by type
            final incomeBudgets = budgetWithSpent.where((b) => (b['category'] as Category).type == 'Income').toList();
            final expenseBudgets = budgetWithSpent.where((b) => (b['category'] as Category).type == 'Expense').toList();
            // Sort by how close to limit (descending)
            incomeBudgets.sort((a, b) => (b['percent'] as double).compareTo(a['percent'] as double));
            expenseBudgets.sort((a, b) => (b['percent'] as double).compareTo(a['percent'] as double));
            // Take top 2 from each
            final topBudgets = [...incomeBudgets.take(2), ...expenseBudgets.take(2)];
            if (topBudgets.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(24.0),
                child: Center(child: Text('No budgets to display.', style: GoogleFonts.poppins(fontSize: 16))),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Budgets', style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => BudgetScreen()));
                      },
                      icon: Icon(Icons.add, size: 18),
                      label: Text('ADD NEW', style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                      style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary),
                    ),
                  ],
                ),
                SizedBox(
                  height: 210,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: topBudgets.length,
                    itemBuilder: (context, index) {
                      final cat = topBudgets[index]['category'] as Category;
                      final spent = topBudgets[index]['spent'] as double;
                      final percent = topBudgets[index]['percent'] as double;
                      final percentColor = cat.type == 'Income' ? Colors.green : Colors.red;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: LinearGradient(
                              colors: [
                                theme.colorScheme.primary.withOpacity(0.85),
                                theme.colorScheme.secondary.withOpacity(0.7),
                                theme.colorScheme.primaryContainer.withOpacity(0.6),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 8,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        cat.name,
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.more_horiz, color: Colors.white),
                                        onPressed: () {
                                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => BudgetScreen()));
                                        },
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 24),
                                  Text(
                                    '${currencyProvider.currencySymbol}${currencyProvider.convert(spent).toStringAsFixed(0)} / ${currencyProvider.currencySymbol}${currencyProvider.convert(cat.limit!).toStringAsFixed(0)}',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 22,
                                      letterSpacing: 1,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    'This Month',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white70,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(height: 12),
                Center(
                  child: SmoothPageIndicator(
                    controller: _pageController,
                    count: topBudgets.length,
                    effect: WormEffect(
                      dotColor: Colors.grey.shade300,
                      activeDotColor: theme.colorScheme.primary,
                      dotHeight: 8,
                      dotWidth: 8,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}