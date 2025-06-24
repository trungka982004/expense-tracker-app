import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/firebase_service.dart';
import '../models/expense_transaction.dart';
import '../models/category.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker_aapp/utils/message_utils.dart';
import 'add_transaction_screen.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/utils/currency_provider.dart';
import 'package:expense_tracker_aapp/providers/user_provider.dart';
import 'package:expense_tracker_aapp/utils/image_utils.dart';
import 'package:expense_tracker_aapp/widgets/custom_app_bar.dart';
import 'dart:ui';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  String _selectedType = 'All'; // Default to show all transactions
  String _selectedFilter = 'Today'; // Default period filter
  DateTime _selectedDate = DateTime.now(); // For monthly view
  Category? _selectedCategory; // For category filtering

  // Consistent spacing constants
  static const double _horizontalPadding = 16.0;
  static const double _verticalSpacing = 16.0;
  static const double _cardBorderRadius = 12.0;
  static const double _cardElevation = 2.0;

  @override
  void initState() {
    super.initState();
  }

  // Text styles
  TextStyle get _screenTitle => GoogleFonts.poppins(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).textTheme.titleLarge?.color,
      );

  TextStyle get _transactionDescription => GoogleFonts.poppins(
        fontWeight: FontWeight.w500,
        fontSize: 16,
        color: Theme.of(context).textTheme.titleMedium?.color,
      );

  TextStyle get _transactionAmountIncome => GoogleFonts.poppins(
        fontWeight: FontWeight.w600,
        color: Colors.green[700],
      );

  TextStyle get _transactionAmountExpense => GoogleFonts.poppins(
        fontWeight: FontWeight.w600,
        color: Colors.red[700],
      );

  TextStyle get _transactionDate => GoogleFonts.poppins(
        fontSize: 12,
        color: Theme.of(context).textTheme.bodyMedium?.color,
      );

  TextStyle get _transactionCategory => GoogleFonts.poppins(
        fontSize: 13,
        color: Theme.of(context).textTheme.bodyMedium?.color,
      );

  TextStyle get _filterLabel => GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onPrimary,
      );

  TextStyle get _typeFilterLabel => GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).textTheme.bodyMedium?.color,
      );

  InputDecoration _commonInputDecoration({required String labelText}) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: GoogleFonts.poppins(color: Theme.of(context).textTheme.bodyMedium?.color),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
      ),
      filled: true,
      fillColor: Theme.of(context).cardColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }

  Future<void> _deleteTransaction(ExpenseTransaction transaction) async {
    final bool confirmDelete = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          title: Text('Delete Transaction', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color)),
          content: Text('Are you sure you want to delete this transaction?', style: GoogleFonts.poppins(color: Theme.of(context).textTheme.bodyMedium?.color)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.primary)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Delete', style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.error)),
            ),
          ],
        );
      },
    );

    if (confirmDelete) {
      try {
        await _firebaseService.deleteTransaction(transaction.id);
        if (mounted) {
          MessageUtils.showSuccessMessage(context, 'Transaction deleted successfully!');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting transaction: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }
  }

  void _editTransaction(ExpenseTransaction transaction) async {
    final result = await Navigator.push(
      context,
      _slideRoute(AddTransactionScreen(transaction: transaction)),
    );
    if (result != null && result is String && mounted) {
      MessageUtils.showSuccessMessage(context, result);
    }
  }

  void _changeMonth(bool isNext) {
    setState(() {
      _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + (isNext ? 1 : -1), 1);
      _selectedFilter = 'Month'; // Ensure the filter is set to month
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent, // Let the gradient from HomeScreen show through
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(
                  child: SizedBox(height: kToolbarHeight + 16), // Padding for the AppBar
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
                    child: StreamBuilder<List<ExpenseTransaction>>(
                      stream: _firebaseService.getTransactions(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          return Center(child: Text('Error: \\${snapshot.error}'));
                        }
                        final transactions = snapshot.data ?? [];
                        double totalIncome = 0;
                        double totalExpenses = 0;
                        for (var transaction in transactions) {
                          if (transaction.type == 'Income') {
                            totalIncome += transaction.amount;
                          } else if (transaction.type == 'Expense') {
                            totalExpenses += transaction.amount;
                          }
                        }
                        final balance = totalIncome - totalExpenses;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildFilterSection(balance),
                            const SizedBox(height: _verticalSpacing),
                            _buildTypeFilterSection(constraints.maxWidth),
                            const SizedBox(height: _verticalSpacing),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(_horizontalPadding, 0, _horizontalPadding, 80), // Added bottom padding
                  sliver: StreamBuilder<List<ExpenseTransaction>>(
                    stream: _firebaseService.getTransactions(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SliverToBoxAdapter(
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      if (snapshot.hasError) {
                        return SliverToBoxAdapter(
                          child: Center(
                            child: Text('Error: \\${snapshot.error}', style: _transactionCategory.copyWith(color: Theme.of(context).colorScheme.error)),
                          ),
                        );
                      }

                      final transactions = snapshot.data ?? [];
                      return _buildResponsiveTransactionList(transactions, _selectedType, _selectedFilter, _selectedCategory, constraints.maxWidth, _selectedDate);
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterSection(double balance) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(_cardBorderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor.withOpacity(0.4),
            borderRadius: BorderRadius.circular(_cardBorderRadius),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            children: [
              if (_selectedFilter == 'Month')
                _buildMonthSelector()
              else
                _buildPeriodFilterChips(),
              const SizedBox(height: 12),
              Text(
                'Total Balance: ${Provider.of<CurrencyProvider>(context).currencySymbol}${NumberFormat.compact().format(balance)}',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).textTheme.titleMedium?.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _changeMonth(false),
          tooltip: 'Previous Month',
        ),
        Expanded(
          child: Text(
            DateFormat('MMMM yyyy').format(_selectedDate),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () => _changeMonth(true),
          tooltip: 'Next Month',
        ),
      ],
    );
  }

  Widget _buildPeriodFilterChips() {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: ['Today', 'Week', 'Month', 'Year'].map((period) {
          bool isSelected = _selectedFilter == period;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ChoiceChip(
              label: Text(period),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedFilter = period;
                    if (period == 'Month') {
                      _selectedDate = DateTime.now();
                    }
                  });
                }
              },
              backgroundColor: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.2) : Theme.of(context).chipTheme.backgroundColor,
              selectedColor: Theme.of(context).colorScheme.primary,
              labelStyle: GoogleFonts.poppins(
                color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color,
                fontWeight: FontWeight.w500,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey.withOpacity(0.5),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTypeFilterSection(double maxWidth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Filter by Type',
          style: GoogleFonts.poppins(
            fontSize: maxWidth > 600 ? 18 : 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Wrap(
            spacing: maxWidth > 600 ? 20.0 : 12.0,
            runSpacing: maxWidth > 600 ? 20.0 : 12.0,
            alignment: WrapAlignment.center,
            children: [
              FilterChip(
                label: Text(
                  'All',
                  style: _typeFilterLabel.copyWith(
                    color: _selectedType == 'All'
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
                selected: _selectedType == 'All',
                onSelected: (selected) {
                  if (mounted) {
                    setState(() {
                      _selectedType = 'All';
                      _selectedCategory = null;
                    });
                  }
                },
                backgroundColor: Theme.of(context).cardColor,
                selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                side: BorderSide(
                  color: _selectedType == 'All'
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                ),
                padding: EdgeInsets.symmetric(horizontal: maxWidth > 600 ? 20 : 12, vertical: maxWidth > 600 ? 12 : 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              FilterChip(
                label: Text(
                  'Income',
                  style: _typeFilterLabel.copyWith(
                    color: _selectedType == 'Income'
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
                selected: _selectedType == 'Income',
                onSelected: (selected) {
                  if (mounted) {
                    setState(() {
                      _selectedType = 'Income';
                      _selectedCategory = null;
                    });
                  }
                },
                backgroundColor: Theme.of(context).cardColor,
                selectedColor: Colors.green[600],
                checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                side: BorderSide(
                  color: _selectedType == 'Income'
                      ? Colors.green[600]!
                      : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                ),
                padding: EdgeInsets.symmetric(horizontal: maxWidth > 600 ? 20 : 12, vertical: maxWidth > 600 ? 12 : 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              FilterChip(
                label: Text(
                  'Expense',
                  style: _typeFilterLabel.copyWith(
                    color: _selectedType == 'Expense'
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
                selected: _selectedType == 'Expense',
                onSelected: (selected) {
                  if (mounted) {
                    setState(() {
                      _selectedType = 'Expense';
                      _selectedCategory = null;
                    });
                  }
                },
                backgroundColor: Theme.of(context).cardColor,
                selectedColor: Colors.red[600],
                checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                side: BorderSide(
                  color: _selectedType == 'Expense'
                      ? Colors.red[600]!
                      : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                ),
                padding: EdgeInsets.symmetric(horizontal: maxWidth > 600 ? 20 : 12, vertical: maxWidth > 600 ? 12 : 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              FilterChip(
                label: Text(
                  'Categories',
                  style: _typeFilterLabel.copyWith(
                    color: _selectedCategory != null
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
                selected: _selectedCategory != null,
                onSelected: (selected) {
                  _showCategoryDrawer();
                },
                backgroundColor: Theme.of(context).cardColor,
                selectedColor: Colors.orange[700],
                checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                side: BorderSide(
                  color: _selectedCategory != null
                      ? Colors.orange[700]!
                      : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                ),
                padding: EdgeInsets.symmetric(horizontal: maxWidth > 600 ? 20 : 12, vertical: maxWidth > 600 ? 12 : 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showCategoryDrawer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StreamBuilder<List<Category>>(
          stream: _firebaseService.getCategories(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text('Error: ${snapshot.error}'),
              );
            }

            final categories = snapshot.data ?? [];

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Select Category',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.titleLarge?.color,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return ListTile(
                        leading: Icon(
                          category.type == 'Income' ? Icons.arrow_upward : Icons.arrow_downward,
                          color: category.type == 'Income' ? Colors.green[600] : Colors.red[600],
                        ),
                        title: Text(
                          category.name,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: Theme.of(context).textTheme.bodyLarge?.color,
                          ),
                        ),
                        onTap: () {
                          if (mounted) {
                            setState(() {
                              _selectedCategory = category;
                              _selectedType = 'All'; // Reset to show all when selecting category
                            });
                          }
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildResponsiveTransactionList(List<ExpenseTransaction> transactions, String typeFilter, String periodFilter, Category? categoryFilter, double maxWidth, DateTime selectedDate) {
    List<ExpenseTransaction> filteredTransactions = transactions;

    // Apply type filter
    if (typeFilter != 'All') {
      filteredTransactions = filteredTransactions.where((t) => t.type == typeFilter).toList();
    }

    // Apply period filter
    DateTime now = DateTime.now();
    DateTime startOfToday = DateTime(now.year, now.month, now.day);
    DateTime startOfWeek = startOfToday.subtract(Duration(days: now.weekday - 1));
    DateTime startOfYear = DateTime(now.year, 1, 1);
    
    DateTime selectedMonthStart = DateTime(selectedDate.year, selectedDate.month, 1);
    DateTime selectedMonthEnd = DateTime(selectedDate.year, selectedDate.month + 1, 0);

    switch (periodFilter) {
      case 'Today':
        filteredTransactions = filteredTransactions.where((t) {
          return !t.date.isBefore(startOfToday) && t.date.isBefore(startOfToday.add(const Duration(days: 1)));
        }).toList();
        break;
      case 'Week':
        filteredTransactions = filteredTransactions.where((t) {
          return !t.date.isBefore(startOfWeek) && t.date.isBefore(startOfWeek.add(const Duration(days: 7)));
        }).toList();
        break;
      case 'Month':
        filteredTransactions = filteredTransactions.where((t) {
          return !t.date.isBefore(selectedMonthStart) && !t.date.isAfter(selectedMonthEnd);
        }).toList();
        break;
      case 'Year':
        filteredTransactions = filteredTransactions.where((t) {
          return t.date.year == now.year;
        }).toList();
        break;
    }

    // Apply category filter
    if (categoryFilter != null) {
      filteredTransactions = filteredTransactions.where((t) => t.category == categoryFilter.name).toList();
    }

    if (filteredTransactions.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 50),
            child: Text(
              'No transactions found for the selected criteria.',
              style: _transactionCategory,
            ),
          ),
        ),
      );
    }
    
    final groupedTransactions = _groupTransactionsByDate(filteredTransactions);
    final sortedDates = groupedTransactions.keys.toList()..sort((a, b) => b.compareTo(a));

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final date = sortedDates[index];
          final dayTransactions = groupedTransactions[date]!;
          return _buildTransactionGroupCard(date, dayTransactions);
        },
        childCount: sortedDates.length,
      ),
    );
  }

  Map<DateTime, List<ExpenseTransaction>> _groupTransactionsByDate(List<ExpenseTransaction> transactions) {
    Map<DateTime, List<ExpenseTransaction>> grouped = {};
    for (var transaction in transactions) {
      DateTime dateKey = DateTime(transaction.date.year, transaction.date.month, transaction.date.day);
      if (grouped[dateKey] == null) {
        grouped[dateKey] = [];
      }
      grouped[dateKey]!.add(transaction);
    }
    return grouped;
  }

  Widget _buildTransactionGroupCard(DateTime date, List<ExpenseTransaction> transactions) {
    return Card(
      elevation: _cardElevation,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_cardBorderRadius)),
      color: Colors.transparent, // Make card transparent to show blur behind it
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_cardBorderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_cardBorderRadius),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
              color: Theme.of(context).cardColor.withOpacity(0.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Text(
                    DateFormat('EEEE, MMMM d, yyyy').format(date),
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Theme.of(context).textTheme.titleLarge?.color,
                    ),
                  ),
                ),
                const Divider(height: 1),
                ...transactions.map((transaction) => _buildTransactionTile(transaction)).toList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionTile(ExpenseTransaction transaction) {
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);

    return Dismissible(
      key: ValueKey(transaction.id),
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Row(
          children: [
            Icon(Icons.delete, color: Colors.white),
            SizedBox(width: 8),
            Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      secondaryBackground: Container(
        color: Colors.blue,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Edit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 8),
            Icon(Icons.edit, color: Colors.white),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          _deleteTransaction(transaction);
          return false; // Let the stream handle removal
        } else if (direction == DismissDirection.endToStart) {
          _editTransaction(transaction);
          return false;
        }
        return false;
      },
      child: ListTile(
        leading: Icon(
          Category.getIconForCategory(transaction.category),
          color: transaction.type == 'Income' ? Colors.green : Colors.red,
        ),
        title: Text(transaction.description, style: _transactionDescription),
        subtitle: Text(transaction.category, style: _transactionCategory),
        trailing: Text(
          '${transaction.type == 'Income' ? '+' : '-'} ${currencyProvider.currencySymbol}${NumberFormat.currency(symbol: '', decimalDigits: 2).format(currencyProvider.convert(transaction.amount))}',
          style: transaction.type == 'Income' ? _transactionAmountIncome : _transactionAmountExpense,
        ),
      ),
    );
  }

  Route _slideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.0, 1.0);
        const end = Offset.zero;
        const curve = Curves.ease;
        var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }
}