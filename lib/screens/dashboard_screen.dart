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
import 'package:expense_tracker_aapp/models/wallet.dart';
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
  final void Function(int)? onTabChange;
  const DashboardScreen({Key? key, this.onTabChange}) : super(key: key);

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
  static const double _verticalSpacing = 12.0;
  static const double _cardBorderRadius = 24.0;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<List<ExpenseTransaction>>(
        stream: _transactionsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          final transactions = snapshot.data ?? [];
          return SafeArea(
            bottom: false,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 600),
                      padding: const EdgeInsets.all(_horizontalPadding),
                      child: _buildSummaryCard(transactions),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 600),
                      padding: EdgeInsets.symmetric(
                        horizontal: _horizontalPadding,
                        vertical: _verticalSpacing,
                      ),
                      child: _buildWalletsSection(context),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 600),
                      padding: EdgeInsets.only(
                        left: _horizontalPadding,
                        right: _horizontalPadding,
                        top: _verticalSpacing,
                        bottom: _verticalSpacing,
                      ),
                      child: _buildBudgetCardSection(context),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 600),
                      padding: EdgeInsets.symmetric(
                        horizontal: _horizontalPadding,
                        vertical: _verticalSpacing,
                      ),
                      child: _buildQuickAccessSection(context),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 600),
                      padding: EdgeInsets.symmetric(
                        horizontal: _horizontalPadding,
                        vertical: _verticalSpacing,
                      ),
                      child: _buildRecentTransactionsHeader(context),
                    ),
                  ),
                ),
                if (transactions.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: Text(
                        'No transactions this month.',
                        style: GoogleFonts.poppins(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.black87,
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: _horizontalPadding,
                            vertical: 4.0,
                          ),
                          child: _buildTransactionTile(transactions[index]),
                        );
                      },
                      childCount: transactions.take(5).length,
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(height: 100),
                ),
              ],
            ),
          );
        },
      ),
    );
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
            Icon(Icons.info_outline, color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : Colors.grey[600], size: 50),
            const SizedBox(height: 10),
            Text(
              'no_transactions_for_this_month_yet',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white70
                    : Colors.grey[700],
              ),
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

  Widget _buildSummaryCard(List<ExpenseTransaction> transactions) {
    final currencyProvider = Provider.of<CurrencyProvider>(context);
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

    final displayIncome = currencyProvider.convert(totalIncome);
    final displayExpenses = currencyProvider.convert(totalExpenses);
    final displayBalance = currencyProvider.convert(balance);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
        double fontSize = constraints.maxWidth > 600 ? 20.0 : 16.0;
        double iconSize = constraints.maxWidth > 600 ? 32.0 : 24.0;
        double cardPadding = isLandscape ? 12.0 : 20.0;
        if (isLandscape) {
          fontSize *= 0.85;
          iconSize *= 0.85;
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(_cardBorderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: EdgeInsets.all(cardPadding),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor.withOpacity(0.4),
                borderRadius: BorderRadius.circular(_cardBorderRadius),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _frostedSummaryItem(context, icon: Icons.arrow_upward, label: 'Income', value: '${currencyProvider.currencySymbol}${NumberFormat.compact().format(displayIncome)}', color: Colors.green, fontSize: fontSize, iconSize: iconSize),
                  _frostedSummaryItem(context, icon: Icons.arrow_downward, label: 'Expenses', value: '${currencyProvider.currencySymbol}${NumberFormat.compact().format(displayExpenses)}', color: Colors.red, fontSize: fontSize, iconSize: iconSize),
                  _frostedSummaryItem(context, icon: Icons.account_balance_wallet, label: 'Balance', value: '${currencyProvider.currencySymbol}${NumberFormat.compact().format(displayBalance)}', color: Theme.of(context).colorScheme.primary, fontSize: fontSize, iconSize: iconSize),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _frostedSummaryItem(BuildContext context, {required IconData icon, required String label, required String value, required Color color, required double fontSize, required double iconSize}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: color.withOpacity(0.18),
            shape: BoxShape.circle,
          ),
          padding: EdgeInsets.all(iconSize * 0.32),
          child: Icon(icon, color: color, size: iconSize),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: fontSize * 0.8,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white70
                : Theme.of(context).textTheme.titleMedium?.color?.withOpacity(0.85),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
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
          return const SizedBox.shrink();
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
            
            List<Map<String, dynamic>> expenseBudgets = budgetWithSpent
                .where((b) => (b['category'] as Category).type == 'Expense' && (b['percent'] as double) > 0)
                .toList();
            expenseBudgets.sort((a, b) => (b['percent'] as double).compareTo(a['percent'] as double));
            List<Map<String, dynamic>> incomeBudgets = budgetWithSpent
                .where((b) => (b['category'] as Category).type == 'Income' && (b['percent'] as double) > 0)
                .toList();
            incomeBudgets.sort((a, b) => (b['percent'] as double).compareTo(a['percent'] as double));
            final topBudgets = [
              ...expenseBudgets.take(2),
              ...incomeBudgets.take(2),
            ]; // 2 top Expense + 2 top Income

            if (topBudgets.isEmpty) {
              return const SizedBox.shrink();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Budgets', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color)),
                    TextButton.icon(
                      onPressed: () {
                        widget.onTabChange?.call(2);
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text('ADD NEW', style: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: theme.colorScheme.primary)),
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
                            boxShadow: const [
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
                                        icon: const Icon(Icons.more_horiz, color: Colors.white),
                                        onPressed: () {
                                          widget.onTabChange?.call(2);
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    currencyProvider.currency == 'VND'
                                        ? '${currencyProvider.currencySymbol}${CurrencyProvider.formatVND(currencyProvider.convert(spent).round())} / ${currencyProvider.currencySymbol}${CurrencyProvider.formatVND(currencyProvider.convert(cat.limit!).round())}'
                                        : '${currencyProvider.currencySymbol}${currencyProvider.convert(spent).toStringAsFixed(0)} / ${currencyProvider.currencySymbol}${currencyProvider.convert(cat.limit!).toStringAsFixed(0)}',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 22,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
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
                const SizedBox(height: 12),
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
  
  Widget _buildQuickAccessSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Access',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        const SizedBox(height: 8),
        _buildQuickAccessGrid(),
      ],
    );
  }

  Widget _buildQuickAccessGrid() {
    final shortcuts = _getShortcuts();
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final crossAxisCount = isLandscape ? 6 : 3;
    final screenWidth = MediaQuery.of(context).size.width;
    final gridHorizontalPadding = screenWidth > 400 ? 20.0 : 8.0;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: gridHorizontalPadding, vertical: 4),
      itemCount: shortcuts.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, i) {
        final shortcut = shortcuts[i];
        return _buildShortcutCard(
          shortcut['title'],
          shortcut['icon'],
          shortcut['color'],
          shortcut['onTap'],
          isCompact: true,
        );
      },
    );
  }

  List<Map<String, dynamic>> _getShortcuts() {
    return [
      {
        'title': 'New Entry',
        'icon': Icons.add_circle_outline,
        'color': Color(0xFFFFF59D), // Light Yellow
        'onTap': () => Navigator.pushNamed(context, '/add_transaction'),
      },
      {
        'title': 'Categories',
        'icon': Icons.category_outlined,
        'color': Color(0xFFFF9800), // Orange
        'onTap': () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoriesManageScreen())),
      },
      {
        'title': 'Budgets',
        'icon': Icons.assessment_outlined,
        'color': Color(0xFFFFD600), // Strong Yellow
        'onTap': () => widget.onTabChange?.call(2),
      },
      {
        'title': 'Analysis',
        'icon': Icons.pie_chart_outline,
        'color': Color(0xFF9C27B0), // Purple
        'onTap': () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AnalysisScreen())),
      },
      {
        'title': 'Transactions',
        'icon': Icons.list_alt_outlined,
        'color': Color(0xFFFF5252), // Vibrant Red
        'onTap': () => widget.onTabChange?.call(1),
      },
      {
        'title': 'Settings',
        'icon': Icons.settings,
        'color': Color(0xFF757575), // Grey
        'onTap': () => widget.onTabChange?.call(3),
      },
    ];
  }

  Widget _buildShortcutCard(String title, IconData icon, Color color, VoidCallback onTap, {bool isCompact = false}) {
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final double iconSize = isCompact ? 24 : (isLandscape ? 26 : 30);
    final double fontSize = isCompact ? 13 : (isLandscape ? 13 : 15);
    final double cardPadding = isCompact ? 8 : (isLandscape ? 8 : 12);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_cardBorderRadius),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_cardBorderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            padding: EdgeInsets.all(cardPadding),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withOpacity(0.18),
                  color.withOpacity(0.10),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(_cardBorderRadius),
              border: Border.all(color: Colors.white.withOpacity(0.13)),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.18),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: iconSize,
                  color: color,
                  shadows: [
                    Shadow(
                      color: color.withOpacity(0.18),
                      blurRadius: 3,
                    ),
                  ],
                ),
                SizedBox(height: isCompact ? 6 : (isLandscape ? 6 : 8)),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: fontSize,
                    color: color,
                  ),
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

  Widget _buildRecentTransactionsHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              'Recent Transactions',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.titleLarge?.color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () {
              widget.onTabChange?.call(1);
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
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white70
                    : Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(ExpenseTransaction transaction) {
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return ListTile(
      leading: Icon(
        Category.getIconForCategory(transaction.category),
        color: transaction.type == 'Income'
            ? (isDarkMode ? Colors.green[300] : Colors.green[700])
            : (isDarkMode ? Colors.red[300] : Colors.red[700]),
        size: 30,
      ),
      title: Text(
        transaction.description,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          color: isDarkMode ? Colors.white : Colors.black87,
        ),
      ),
      subtitle: Text(
        transaction.walletName != null 
            ? '${transaction.category} • ${transaction.walletName}' 
            : transaction.category,
        style: GoogleFonts.poppins(
          fontSize: 14,
          color: isDarkMode ? Colors.grey[300] : Colors.grey[800],
        ),
      ),
      trailing: Text(
        '${transaction.type == 'Income' ? '+' : '-'} ${currencyProvider.currencySymbol}${NumberFormat.currency(symbol: '', decimalDigits: 2).format(currencyProvider.convert(transaction.amount))}',
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          color: transaction.type == 'Income'
              ? (isDarkMode ? Colors.green[300] : Colors.green[700])
              : (isDarkMode ? Colors.red[300] : Colors.red[700]),
        ),
      ),
    );
  }

  Widget _buildWalletsSection(BuildContext context) {
    final theme = Theme.of(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
    return StreamBuilder<List<Wallet>>(
      stream: _firebaseService.getWallets(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        final wallets = snapshot.data ?? [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'My Accounts & Wallets',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.titleLarge?.color,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _showAddWalletDialog(context),
                  color: theme.colorScheme.primary,
                  tooltip: 'Add Wallet',
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (wallets.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: theme.brightness == Brightness.dark
                      ? theme.cardColor.withOpacity(0.4)
                      : Colors.white.withOpacity(0.6),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Bạn chưa có tài khoản hoặc ví nào.',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () async {
                        try {
                          await _firebaseService.initializeDefaultWallets();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Khởi tạo ví mặc định thành công!'),
                                backgroundColor: Colors.green,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Khởi tạo thất bại: $e'),
                                backgroundColor: Colors.red,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.flash_on, size: 16),
                      label: Text(
                        'Khởi tạo ví mặc định',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 95,
                child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: wallets.length,
                itemBuilder: (context, idx) {
                  final wallet = wallets[idx];
                  final displayBalance = currencyProvider.currency == 'VND' 
                      ? CurrencyProvider.formatVND(currencyProvider.convert(wallet.balance).toInt())
                      : currencyProvider.convert(wallet.balance).toStringAsFixed(2);
                  return Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: Container(
                      width: 170,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: theme.brightness == Brightness.dark
                              ? [theme.cardColor.withOpacity(0.55), theme.cardColor.withOpacity(0.35)]
                              : [Colors.white.withOpacity(0.9), Colors.white.withOpacity(0.7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: Colors.white.withOpacity(0.2)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 6,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Icon(
                                wallet.type == 'Bank' ? Icons.account_balance : Icons.account_balance_wallet,
                                color: theme.colorScheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  wallet.name,
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: theme.textTheme.titleMedium?.color,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${currencyProvider.currencySymbol}$displayBalance',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAddWalletDialog(BuildContext context) {
    final nameController = TextEditingController();
    String selectedType = 'Cash';
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text('Add New Wallet', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Wallet Name',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      hintText: 'e.g. Momo, Visa, Cash',
                    ),
                    style: GoogleFonts.poppins(),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    items: ['Cash', 'Bank', 'Credit Card', 'Other'].map((type) {
                      return DropdownMenuItem<String>(
                        value: type,
                        child: Text(type, style: GoogleFonts.poppins()),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedType = val;
                        });
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Wallet Type',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    nameController.dispose();
                    Navigator.pop(context);
                  },
                  child: Text('Cancel', style: GoogleFonts.poppins()),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) return;
                    
                    final newWallet = Wallet(
                      id: _firebaseService.generateWalletId(),
                      userId: FirebaseAuth.instance.currentUser?.uid ?? '',
                      name: nameController.text.trim(),
                      type: selectedType,
                      balance: 0.0,
                      currency: currencyProvider.currency,
                      createdAt: DateTime.now(),
                    );
                    
                    await _firebaseService.addWallet(newWallet);
                    nameController.dispose();
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                  child: Text('Add', style: GoogleFonts.poppins()),
                ),
              ],
            );
          },
        );
      },
    );
  }
}