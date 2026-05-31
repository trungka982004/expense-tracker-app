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

  bool _isSelectionMode = false;
  final Set<ExpenseTransaction> _selectedTransactions = {};
  List<ExpenseTransaction> _filteredTransactions = [];
  List<ExpenseTransaction> _allTransactions = [];
  int _refreshKey = 0; // Add refresh key to force StreamBuilder rebuilds

  // Consistent spacing constants
  static const double _horizontalPadding = 16.0;
  static const double _verticalSpacing = 16.0;
  static const double _cardBorderRadius = 12.0;
  static const double _cardElevation = 2.0;

  // Add a controller and search state
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _searchTextNotifier = ValueNotifier<String>('');

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchTextNotifier.dispose();
    super.dispose();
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
          // Force refresh cache to ensure immediate UI update
          _firebaseService.forceRefreshCache();
          // Increment refresh key to force StreamBuilder rebuild
          setState(() {
            _refreshKey++;
          });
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
    if (mounted) {
      // Force refresh cache to ensure immediate UI update
      _firebaseService.forceRefreshCache();
      // Increment refresh key to force StreamBuilder rebuild
      setState(() {
        _refreshKey++;
      });
      if (result != null && result is String) {
        MessageUtils.showSuccessMessage(context, result);
      }
    }
  }

  void _changeMonth(bool isNext) {
    setState(() {
      _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + (isNext ? 1 : -1), 1);
      _selectedFilter = 'Month'; // Ensure the filter is set to month
    });
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedTransactions.clear();
      }
    });
  }

  void _selectAllTransactions() {
    setState(() {
      if (_selectedTransactions.length == _filteredTransactions.length) {
        _selectedTransactions.clear(); // Deselect all
      } else {
        _selectedTransactions.addAll(_filteredTransactions); // Select all
      }
    });
  }

  Future<void> _deleteSelectedTransactions() async {
    if (_selectedTransactions.isEmpty) return;

    final confirm = await MessageUtils.showConfirmationDialog(
      context,
      'Delete Transactions',
      'Are you sure you want to delete the selected transactions?',
    );

    if (confirm) {
      await _firebaseService.deleteTransactions(_selectedTransactions.map((t) => t.id).toList());
      if (mounted) {
        // Force refresh cache to ensure immediate UI update
        _firebaseService.forceRefreshCache();
        // Increment refresh key to force StreamBuilder rebuild
        setState(() {
          _refreshKey++;
          _selectedTransactions.clear();
          _isSelectionMode = false;
        });
        MessageUtils.showSuccessMessage(context, 'Selected transactions deleted.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent, // Let the gradient from HomeScreen show through
      body: StreamBuilder<List<ExpenseTransaction>>(
        key: ValueKey(_refreshKey),
        stream: _firebaseService.getTransactions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final transactions = snapshot.data ?? [];
          // Store the latest transactions in state
          if (_allTransactions != transactions) {
            _allTransactions = transactions;
          }
          double balance = 0;
          for (var tx in transactions) {
            balance += tx.type == 'Income' ? tx.amount : -tx.amount;
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              return SafeArea(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.zero,
                      sliver: SliverToBoxAdapter(
                        child: Center(
                          child: Container(
                            constraints: BoxConstraints(maxWidth: 600),
                            padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
                            child: Column(
                              children: [
                                _buildHeader(transactions.isNotEmpty),
                                const SizedBox(height: _verticalSpacing),
                                if (!_isSelectionMode) ...[
                                  _buildFilterSection(balance),
                                  const SizedBox(height: _verticalSpacing),
                                  _buildTypeFilterSection(constraints.maxWidth),
                                  const SizedBox(height: _verticalSpacing),
                                ] else ...[
                                  _buildSelectionToolbar(),
                                  const SizedBox(height: _verticalSpacing),
                                ]
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<String>(
                      valueListenable: _searchTextNotifier,
                      builder: (context, searchText, _) {
                        return _buildResponsiveTransactionList(
                          _allTransactions, _selectedType, _selectedFilter, _selectedCategory, constraints.maxWidth, _selectedDate, searchText: searchText
                        );
                      },
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(height: 100),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeader(bool hasTransactions) {
    return Row(
      children: [
        if (_isSelectionMode)
          Expanded(
            child: Text(
              '${_selectedTransactions.length} Selected',
              style: _screenTitle,
            ),
          )
        else ...[
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                _searchTextNotifier.value = value;
              },
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                prefixIcon: Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withOpacity(0.2)),
                ),
                filled: true,
                fillColor: Theme.of(context).cardColor.withOpacity(0.8),
                isDense: true,
              ),
              style: GoogleFonts.poppins(fontSize: 16),
            ),
          ),
        ],
        if (hasTransactions)
          TextButton(
            onPressed: _toggleSelectionMode,
            child: Text(
              _isSelectionMode ? 'Cancel' : 'Select',
              style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.primary),
            ),
          )
      ],
    );
  }

  Widget _buildSelectionToolbar() {
    bool isAllSelected = _selectedTransactions.length == _filteredTransactions.length &&
        _filteredTransactions.isNotEmpty;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton.icon(
          icon: Icon(isAllSelected ? Icons.check_box : Icons.check_box_outline_blank),
          label: Text(isAllSelected ? 'Deselect All' : 'Select All'),
          onPressed: _selectAllTransactions,
        ),
        IconButton(
          icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
          onPressed: _deleteSelectedTransactions,
        ),
      ],
    );
  }

  Widget _buildFilterSection(double balance) {
    final theme = Theme.of(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final displayBalance = currencyProvider.convert(balance);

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
              _buildPeriodFilterChips(),
              if (_selectedFilter == 'Month')
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: _buildMonthSelector(),
                ),
              const SizedBox(height: 12),
              Text(
                'Total Balance: ${currencyProvider.currencySymbol}${NumberFormat.compact().format(displayBalance)}',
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

  Widget _buildResponsiveTransactionList(List<ExpenseTransaction> transactions, String typeFilter, String periodFilter, Category? categoryFilter, double maxWidth, DateTime selectedDate, {String? searchText}) {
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
    DateTime selectedMonthEnd = DateTime(selectedDate.year, selectedDate.month + 1, 0, 23, 59, 59, 999);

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

    // Apply search filter
    final effectiveSearchText = (searchText ?? _searchController.text).trim();
    if (effectiveSearchText.isEmpty) {
      // Show all (no filter)
    } else if (effectiveSearchText.length == 1) {
      // Show all (no filter), do not filter or refresh
    } else {
      // searchText.length >= 2
      filteredTransactions = filteredTransactions.where((t) =>
        t.description.toLowerCase().contains(effectiveSearchText.toLowerCase())
      ).toList();
    }

    _filteredTransactions = filteredTransactions;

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
          return Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: 600),
              child: _buildTransactionGroupCard(date, dayTransactions),
            ),
          );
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Text(
              DateFormat('EEEE, MMMM d, yyyy').format(date),
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          ...transactions.map((transaction) => _buildTransactionTile(transaction)).toList(),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(ExpenseTransaction transaction) {
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
    final isSelected = _selectedTransactions.contains(transaction);
    final isIncome = transaction.type == 'Income';
    final amountColor = isIncome ? Colors.green[700] : Colors.red[700];
    final iconColor = isIncome ? Colors.green[700] : Colors.red[700];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _isSelectionMode
              ? Checkbox(
                  value: isSelected,
                  onChanged: (value) {
                    setState(() {
                      if (value!) {
                        _selectedTransactions.add(transaction);
                      } else {
                        _selectedTransactions.remove(transaction);
                      }
                    });
                  },
                )
              : Icon(
                  Category.getIconForCategory(transaction.category),
                  color: iconColor,
                  size: 28,
                ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.description,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Theme.of(context).textTheme.titleLarge?.color,
                  ),
                ),
                Text(
                  transaction.walletName != null 
                      ? '${transaction.category} • ${transaction.walletName}' 
                      : transaction.category,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'} ${currencyProvider.currencySymbol}${NumberFormat.currency(symbol: '', decimalDigits: 2).format(currencyProvider.convert(transaction.amount))}',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: amountColor,
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Edit',
            child: IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
              onPressed: () => _editTransaction(transaction),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ),
          Tooltip(
            message: 'Delete',
            child: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
              onPressed: () => _deleteTransaction(transaction),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ),
        ],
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