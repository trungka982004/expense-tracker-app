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
        child: LayoutBuilder(
          builder: (context, constraints) {
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(_horizontalPadding),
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
                  padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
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
                      return _buildResponsiveTransactionList(transactions, _selectedType, _selectedFilter, _selectedCategory, constraints.maxWidth);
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
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(_cardBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Balance',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
              Icon(Icons.arrow_drop_up, color: Theme.of(context).colorScheme.onPrimary),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${currencyProvider.currencySymbol}${currencyProvider.convert(balance).toStringAsFixed(2)}',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildFilterButton('Today'),
              _buildFilterButton('Weekly'),
              _buildFilterButton('Monthly'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(String label) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () {
        if (mounted) {
          setState(() {
            _selectedFilter = label;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.onPrimary.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onPrimary.withOpacity(0.5),
          ),
        ),
        child: Text(
          label,
          style: _filterLabel.copyWith(
            color: isSelected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onPrimary,
          ),
        ),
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

  Widget _buildResponsiveTransactionList(List<ExpenseTransaction> transactions, String typeFilter, String periodFilter, Category? categoryFilter, double maxWidth) {
    List<ExpenseTransaction> filteredTransactions = transactions;

    // Apply type filter first (independent of period)
    if (typeFilter == 'Income') {
      filteredTransactions = filteredTransactions.where((t) => t.type == 'Income').toList();
    } else if (typeFilter == 'Expense') {
      filteredTransactions = filteredTransactions.where((t) => t.type == 'Expense').toList();
    }

    // Apply period filter only if type is not 'All'
    if (typeFilter != 'All') {
      DateTime now = DateTime.now();
      if (periodFilter == 'Today') {
        filteredTransactions = filteredTransactions.where((t) => DateTime(t.date.year, t.date.month, t.date.day) == DateTime(now.year, now.month, now.day)).toList();
      } else if (periodFilter == 'Weekly') {
        DateTime startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        filteredTransactions = filteredTransactions.where((t) => t.date.isAfter(startOfWeek) && t.date.isBefore(now.add(const Duration(days: 1)))).toList();
      } else if (periodFilter == 'Monthly') {
        filteredTransactions = filteredTransactions.where((t) => t.date.year == now.year && t.date.month == now.month).toList();
      }
    }

    // Apply category filter
    if (categoryFilter != null) {
      filteredTransactions = filteredTransactions.where((t) => t.category == categoryFilter.name).toList();
    }

    if (filteredTransactions.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, color: Theme.of(context).iconTheme.color, size: 50),
              const SizedBox(height: 16),
              Text(
                'no_transactions_found',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final currencyProvider = Provider.of<CurrencyProvider>(context);

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final transaction = filteredTransactions[index];
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 400 + index * 50),
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 30 * (1 - value)),
                  child: child,
                ),
              );
            },
            child: Dismissible(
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
                    await _deleteTransaction(transaction);
                    return true;
                  }
                  return false;
                } else if (direction == DismissDirection.endToStart) {
                  _editTransaction(transaction);
                  return false;
                }
                return false;
              },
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
                        if (maxWidth > 600) {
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
                                      style: _transactionDescription.copyWith(fontSize: 18),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormat('dd MMMM yyyy').format(transaction.date),
                                      style: _transactionDate.copyWith(fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  transaction.category,
                                  style: _transactionCategory.copyWith(fontSize: 14),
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
                                      style: _transactionDescription,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormat('dd MMMM yyyy').format(transaction.date),
                                      style: _transactionDate,
                                    ),
                                    Text(
                                      transaction.category,
                                      style: _transactionCategory,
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
                ],
              ),
            ),
          );
        },
        childCount: filteredTransactions.length,
      ),
    );
  }

  PageRouteBuilder _slideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.ease;
        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }
}