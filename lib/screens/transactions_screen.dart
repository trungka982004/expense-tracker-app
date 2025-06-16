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

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  String _selectedType = 'All'; // Default to show all transactions
  Category? _selectedCategory; // Change type to Category?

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
        fontSize: 14,
        color: Theme.of(context).textTheme.bodyMedium?.color,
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

  // Function to handle transaction deletion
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

  // Function to handle transaction editing
  void _editTransaction(ExpenseTransaction transaction) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(transaction: transaction),
      ),
    );

    // If the edit screen returned a success message, display it
    if (result != null && result is String && mounted) {
      MessageUtils.showSuccessMessage(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        title: Text(
          'Transactions',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
              child: Icon(
                Icons.person,
                color: Theme.of(context).colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width * 0.04,
            vertical: 16.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFilterSection(),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<List<ExpenseTransaction>>(
                  stream: _firebaseService.getTransactions(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Error: ${snapshot.error}', style: _transactionCategory.copyWith(color: Theme.of(context).colorScheme.error)),
                      );
                    }

                    final transactions = snapshot.data ?? [];

                    return _buildTransactionList(transactions, _selectedType, _selectedCategory);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter Transactions',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            return Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.spaceAround,
              children: [
                _buildFilterCard(
                  'Income',
                  Colors.green[600]!,
                  Icons.arrow_upward,
                  'Income',
                  constraints.maxWidth,
                ),
                _buildFilterCard(
                  'Expense',
                  Colors.red[600]!,
                  Icons.arrow_downward,
                  'Expense',
                  constraints.maxWidth,
                ),
                _buildFilterCard(
                  'Categories',
                  Theme.of(context).colorScheme.primary,
                  Icons.category,
                  'All',
                  constraints.maxWidth,
                  onTap: () => _showCategoryDrawer(),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildFilterCard(String title, Color color, IconData icon, String type, double maxWidth, {VoidCallback? onTap}) {
    bool isSelected = _selectedType == type;
    double fontSize = maxWidth > 600 ? 16 : maxWidth * 0.04;
    double iconSize = maxWidth > 600 ? 24 : maxWidth * 0.06;

    return GestureDetector(
      onTap: onTap ?? () {
        setState(() {
          _selectedType = type;
          _selectedCategory = null;
        });
      },
      child: Container(
        width: maxWidth > 600 ? 150 : maxWidth * 0.28,
        child: Card(
          color: isSelected ? color.withOpacity(0.3) : Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: isSelected ? BorderSide(color: color, width: 2) : BorderSide.none,
          ),
          elevation: 4,
          child: Padding(
            padding: EdgeInsets.all(maxWidth * 0.03),
            child: Column(
              children: [
                Icon(icon, color: isSelected ? Colors.white : color, size: iconSize),
                SizedBox(height: maxWidth * 0.02),
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
                          setState(() {
                            _selectedCategory = category;
                            _selectedType = 'All';
                          });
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

  Widget _buildTransactionList(List<ExpenseTransaction> transactions, String typeFilter, Category? categoryFilter) {
    List<ExpenseTransaction> filteredTransactions = transactions;

    if (typeFilter != 'All') {
      filteredTransactions = filteredTransactions.where((t) => t.type == typeFilter).toList();
    }

    if (categoryFilter != null) {
      filteredTransactions = filteredTransactions.where((t) => t.category == categoryFilter.name).toList();
    }

    if (filteredTransactions.isEmpty) {
      return Center(
        child: Text(
          'No transactions found.',
          style: GoogleFonts.poppins(
            fontSize: 16,
            color: Theme.of(context).textTheme.bodyMedium?.color,
          ),
        ),
      );
    }

    final currencyProvider = Provider.of<CurrencyProvider>(context);

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: filteredTransactions.length,
      itemBuilder: (context, index) {
        final transaction = filteredTransactions[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: Theme.of(context).cardColor,
          child: Padding(
            padding: const EdgeInsets.all(12),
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
                          fontSize: 14,
                          color: Theme.of(context).textTheme.bodyMedium?.color,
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
    );
  }
} 