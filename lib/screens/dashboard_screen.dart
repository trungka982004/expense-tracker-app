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
              'No transactions for this month yet.',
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
        double chartSize = constraints.maxWidth > 600 ? 300 : constraints.maxWidth * 0.7;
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
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        title: Text(
          'Dashboard',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        actions: [
          _isLoadingAvatar
              ? const CircularProgressIndicator(color: Colors.white)
              : CircleAvatar(
                  radius: 20,
                  backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                  backgroundImage: _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
                  child: _avatarUrl == null
                      ? Icon(
                          Icons.person,
                          color: Theme.of(context).colorScheme.onSecondaryContainer,
                        )
                      : null,
                ),
          const SizedBox(width: 16),
        ],
      ),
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
                    'No transactions found for this month.',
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
                    padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.04),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: MediaQuery.of(context).size.width * 0.03,
                            vertical: MediaQuery.of(context).size.height * 0.015,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(15.0),
                            boxShadow: [
                              BoxShadow(
                                color: Theme.of(context).shadowColor.withOpacity(0.2),
                                spreadRadius: 2,
                                blurRadius: 5,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Current Month: $_selectedMonth',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).textTheme.titleLarge?.color,
                                    ),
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
                        SizedBox(height: MediaQuery.of(context).size.height * 0.02),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            return Wrap(
                              spacing: 8.0,
                              runSpacing: 8.0,
                              alignment: WrapAlignment.spaceAround,
                              children: [
                                _buildSummaryCard(
                                  'Income',
                                  totalIncome,
                                  Colors.green[600]!,
                                  Icons.arrow_upward,
                                  constraints.maxWidth,
                                ),
                                _buildSummaryCard(
                                  'Expenses',
                                  totalExpenses,
                                  Colors.red[600]!,
                                  Icons.arrow_downward,
                                  constraints.maxWidth,
                                ),
                                _buildSummaryCard(
                                  'Balance',
                                  balance,
                                  Theme.of(context).colorScheme.primary,
                                  Icons.account_balance_wallet,
                                  constraints.maxWidth,
                                ),
                              ],
                            );
                          },
                        ),
                        SizedBox(height: MediaQuery.of(context).size.height * 0.03),
                        Center(
                          child: Container(
                            width: MediaQuery.of(context).size.width * 0.9,
                            padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.04),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(15.0),
                              boxShadow: [
                                BoxShadow(
                                  color: Theme.of(context).shadowColor.withOpacity(0.2),
                                  spreadRadius: 2,
                                  blurRadius: 5,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Expense Distribution',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).textTheme.titleLarge?.color,
                                  ),
                                ),
                                SizedBox(height: MediaQuery.of(context).size.height * 0.02),
                                _buildPieChart(transactions),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: MediaQuery.of(context).size.height * 0.03),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Recent Transactions',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).textTheme.titleLarge?.color,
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
                        SizedBox(height: MediaQuery.of(context).size.height * 0.02),
                      ],
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final transaction = transactions[index];
                      final currencyProvider = Provider.of<CurrencyProvider>(context);
                      return Card(
                        margin: EdgeInsets.symmetric(
                          vertical: MediaQuery.of(context).size.height * 0.01,
                          horizontal: MediaQuery.of(context).size.width * 0.04,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                        color: Theme.of(context).cardColor,
                        child: Padding(
                          padding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.04),
                          child: Row(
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
                              SizedBox(width: MediaQuery.of(context).size.width * 0.04),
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
                                '${transaction.type == 'Income' ? '+' : '-'} ${currencyProvider.currencySymbol}${transaction.amount.toStringAsFixed(2)}',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: transaction.type == 'Income' ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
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

  Widget _buildSummaryCard(String title, double amount, Color color, IconData icon, double maxWidth) {
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    double fontSize = maxWidth > 600 ? 20 : maxWidth * 0.05;
    double iconSize = maxWidth > 600 ? 30 : maxWidth * 0.07;

    return Container(
      width: maxWidth > 600 ? 200 : maxWidth * 0.3,
      child: Card(
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        elevation: 4,
        child: Padding(
          padding: EdgeInsets.all(maxWidth * 0.04),
          child: Column(
            children: [
              Icon(icon, color: color, size: iconSize),
              SizedBox(height: maxWidth * 0.02),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: fontSize * 0.7,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
              SizedBox(height: maxWidth * 0.02),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${currencyProvider.currencySymbol}${amount.toStringAsFixed(2)}',
                  style: GoogleFonts.poppins(
                    fontSize: fontSize,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}