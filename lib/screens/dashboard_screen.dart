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
  static const double _cardElevation = 2.0;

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
        // Improved responsive chart sizing
        double chartSize;
        if (constraints.maxWidth > 900) {
          // Large screens (tablets, desktop)
          chartSize = 350;
        } else if (constraints.maxWidth > 600) {
          // Medium screens
          chartSize = 300;
        } else if (constraints.maxWidth > 400) {
          // Small tablets
          chartSize = constraints.maxWidth * 0.7;
        } else {
          // Mobile phones
          chartSize = constraints.maxWidth * 0.8;
        }
        
        // Ensure minimum and maximum sizes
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: CustomAppBar(title: 'DASHBOARD'),
      body: StreamBuilder<List<ExpenseTransaction>>(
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
                          color: Theme.of(context).cardColor,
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
                        LayoutBuilder(
                          builder: (context, constraints) {
                            double cardPadding = constraints.maxWidth > 900
                                ? 32.0
                                : constraints.maxWidth > 600
                                    ? 24.0
                                    : 16.0;
                            double titleFontSize = constraints.maxWidth > 600 ? 22 : 18;
                            return Card(
                              elevation: _cardElevation,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(_cardBorderRadius),
                              ),
                              color: Theme.of(context).cardColor,
                              child: Padding(
                                padding: EdgeInsets.all(cardPadding),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Expense Distribution',
                                      style: GoogleFonts.poppins(
                                        fontSize: titleFontSize,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).textTheme.titleLarge?.color,
                                      ),
                                    ),
                                    SizedBox(height: cardPadding / 2),
                                    Center(
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: constraints.maxWidth > 900
                                              ? 400
                                              : constraints.maxWidth > 600
                                                  ? 350
                                                  : constraints.maxWidth * 0.9,
                                          maxHeight: constraints.maxWidth > 900
                                              ? 400
                                              : constraints.maxWidth > 600
                                                  ? 350
                                                  : constraints.maxWidth * 0.9,
                                        ),
                                        child: _buildPieChart(transactions),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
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
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(_cardBorderRadius),
                          ),
                          elevation: _cardElevation,
                          color: Theme.of(context).cardColor,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                // Responsive layout for transaction cards
                                if (constraints.maxWidth > 600) {
                                  // Wider layout for tablets/desktop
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
                                          color: transaction.type == 'Income' ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.error,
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
                                                fontSize: 18,
                                                color: Theme.of(context).textTheme.titleMedium?.color,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              DateFormat('dd MMMM yyyy').format(transaction.date),
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                color: Theme.of(context).textTheme.bodyMedium?.color,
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
                                            color: Theme.of(context).textTheme.bodyMedium?.color,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      Text(
                                        '${transaction.type == 'Income' ? '+' : '-'} ${currencyProvider.currencySymbol}${currencyProvider.convert(transaction.amount).toStringAsFixed(0)}',
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 18,
                                          color: transaction.type == 'Income' ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.error,
                                        ),
                                      ),
                                    ],
                                  );
                                } else {
                                  // Compact layout for mobile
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
                                          color: transaction.type == 'Income' ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.error,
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
                                                fontSize: 16,
                                                color: Theme.of(context).textTheme.titleMedium?.color,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              DateFormat('dd MMMM yyyy').format(transaction.date),
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Theme.of(context).textTheme.bodyMedium?.color,
                                              ),
                                            ),
                                            Text(
                                              transaction.category,
                                              style: GoogleFonts.poppins(
                                                fontSize: 13,
                                                color: Theme.of(context).textTheme.bodyMedium?.color,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '${transaction.type == 'Income' ? '+' : '-'} ${currencyProvider.currencySymbol}${currencyProvider.convert(transaction.amount).toStringAsFixed(0)}',
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                          color: transaction.type == 'Income' ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.error,
                                        ),
                                      ),
                                    ],
                                  );
                                }
                              },
                            ),
                          ),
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
    );
  }

  Widget _buildSummaryCard(String key, double amount, Color color, IconData icon, double maxWidth) {
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    
    // Improved responsive sizing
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

    // Assign color based on card type key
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
}