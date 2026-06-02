import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/category.dart';
import '../services/firebase_service.dart';
import '../models/expense_transaction.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/utils/currency_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:ui';
import '../widgets/custom_app_bar.dart';
import 'package:expense_tracker_aapp/utils/message_utils.dart';

class BudgetScreen extends StatefulWidget {
  final bool isInBottomNavigation;
  
  const BudgetScreen({super.key, this.isInBottomNavigation = false});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  Category? _editingCategory;
  final TextEditingController _limitController = TextEditingController();
  String _selectedType = 'Expense';
  final Map<String, bool> _expandedBudgets = {};
  int _refreshKey = 0; // Add a refresh key to force StreamBuilder rebuild

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  void _showEditLimitSheet(Category category) {
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
    String defaultHint = '1';
    if (currencyProvider.currency == 'VND') defaultHint = '1.000';
    _limitController.text = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            top: 24.0,
            left: 24.0,
            right: 24.0,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Edit Limit for ${category.name}', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(
                  controller: _limitController,
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    if (currencyProvider.currency == 'VND') {
                      String raw = value.replaceAll('.', '');
                      if (raw.isEmpty) {
                        _limitController.text = '';
                        _limitController.selection = TextSelection.collapsed(offset: 0);
                        return;
                      }
                      final formatted = CurrencyProvider.formatVND(int.parse(raw));
                      _limitController.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(offset: formatted.length),
                      );
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'New Limit',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    suffixText: currencyProvider.currencySymbol,
                    hintText: defaultHint,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: GoogleFonts.poppins()),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        String valueStr = _limitController.text;
                        if (currencyProvider.currency == 'VND') {
                          valueStr = valueStr.replaceAll('.', '');
                        }
                        double? value = double.tryParse(valueStr);
                        if (value == null || value <= 0) {
                          // If empty, use default
                          if (_limitController.text.isEmpty) {
                            value = currencyProvider.currency == 'VND' ? 1000 : 1;
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Please enter a valid positive number.')),
                            );
                            return;
                          }
                        }
                        final limitInBase = currencyProvider.convertToBase(value);
                        final updated = Category(
                          id: category.id,
                          userId: category.userId,
                          name: category.name,
                          type: category.type,
                          createdAt: category.createdAt,
                          limit: limitInBase,
                          icon: category.icon,
                        );
                        await _firebaseService.updateCategory(updated);
                        if (mounted) {
                          Navigator.pop(context);
                          // Force refresh cache to ensure immediate UI update
                          _firebaseService.forceRefreshCache();
                          // Increment refresh key to force StreamBuilder rebuild
                          setState(() {
                            _refreshKey++;
                          });
                          // Show success message and force UI refresh
                          MessageUtils.showSuccessMessage(context, 'Budget updated successfully!');
                        }
                      },
                      child: Text('Save', style: GoogleFonts.poppins()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _resetBudgets() async {
    final confirmed = await MessageUtils.showConfirmationDialog(
      context,
      'Reset Budgets',
      'Are you sure you want to reset all $_selectedType budgets to 0?',
    );

    if (confirmed) {
      await _firebaseService.resetAllBudgets(_selectedType);
      if (mounted) {
        // Force refresh cache to ensure immediate UI update
        _firebaseService.forceRefreshCache();
        // Increment refresh key to force StreamBuilder rebuild
        setState(() {
          _refreshKey++;
        });
        MessageUtils.showSuccessMessage(context, 'All $_selectedType budgets have been reset.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final theme = Theme.of(context);
    return Scaffold(
      extendBody: true,
      
      appBar: widget.isInBottomNavigation ? null : CustomAppBar(
        title: 'Budgets',
        showBack: true,
        onBack: () => Navigator.of(context).pop(),
      ),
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
        child: SafeArea(
          bottom: false,
          child: Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  const SizedBox(height: kToolbarHeight), // Padding for AppBar
                  Expanded(
                    child: StreamBuilder<List<Category>>(
                      key: ValueKey(_refreshKey),
                      stream: _firebaseService.getCategories(),
                      builder: (context, catSnapshot) {
                        print('DEBUG: StreamBuilder categories - connectionState: ${catSnapshot.connectionState}, data length: ${catSnapshot.data?.length ?? 0}');
                        if (catSnapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (catSnapshot.hasError) {
                          return Center(child: Text('Error: ${catSnapshot.error}'));
                        }
                        final categories = (catSnapshot.data ?? []).where((c) => c.type == _selectedType).toList();
                        print('DEBUG: Filtered categories for $_selectedType: ${categories.length}');
                        for (var cat in categories) {
                          print('DEBUG: Category: ${cat.name}, Type: ${cat.type}, Limit: ${cat.limit}');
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
                            // Calculate totals
                            double totalLimit = 0;
                            double totalSpent = 0;
                            for (final cat in categories) {
                              if (cat.limit != null) totalLimit += cat.limit!;
                              final spent = transactions
                                  .where((tx) =>
                                      tx.category == cat.name &&
                                      tx.type == cat.type &&
                                      tx.date.year == now.year &&
                                      tx.date.month == now.month)
                                  .fold(0.0, (sum, tx) => sum + tx.amount);
                              totalSpent += spent;
                            }
                            final percent = totalLimit > 0 ? (totalSpent / totalLimit * 100).clamp(0, 999) : 0;
                            return SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Filter chips
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        ChoiceChip(
                                          label: Text('Expense', style: GoogleFonts.poppins(color: _selectedType == 'Expense' ? theme.colorScheme.onPrimary : theme.textTheme.bodyMedium?.color)),
                                          selected: _selectedType == 'Expense',
                                          selectedColor: theme.colorScheme.primary,
                                          backgroundColor: theme.cardColor,
                                          onSelected: (selected) {
                                            if (selected) setState(() => _selectedType = 'Expense');
                                          },
                                        ),
                                        const SizedBox(width: 12),
                                        ChoiceChip(
                                          label: Text('Income', style: GoogleFonts.poppins(color: _selectedType == 'Income' ? theme.colorScheme.onPrimary : theme.textTheme.bodyMedium?.color)),
                                          selected: _selectedType == 'Income',
                                          selectedColor: theme.colorScheme.primary,
                                          backgroundColor: theme.cardColor,
                                          onSelected: (selected) {
                                            if (selected) setState(() => _selectedType = 'Income');
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Quick Overview
                                  Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        gradient: LinearGradient(
                                          colors: theme.brightness == Brightness.dark
                                              ? [theme.colorScheme.primary, theme.colorScheme.primary.withOpacity(0.7)]
                                              : [theme.colorScheme.primary, theme.colorScheme.primary.withOpacity(0.85)],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: theme.colorScheme.primary.withOpacity(0.25),
                                            blurRadius: 15,
                                            offset: Offset(0, 8),
                                          ),
                                        ],
                                        border: Border.all(color: Colors.white.withOpacity(0.15)),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(20.0),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                                          children: [
                                            Column(
                                              children: [
                                                Text('Total Limit', style: GoogleFonts.poppins(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w500)),
                                                const SizedBox(height: 4),
                                                Text('${currencyProvider.currencySymbol}${currencyProvider.convert(totalLimit).toStringAsFixed(0)}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                                              ],
                                            ),
                                            Column(
                                              children: [
                                                Text('Total Spent', style: GoogleFonts.poppins(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w500)),
                                                const SizedBox(height: 4),
                                                Text('${currencyProvider.currencySymbol}${currencyProvider.convert(totalSpent).toStringAsFixed(0)}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                                              ],
                                            ),
                                            Column(
                                              children: [
                                                Text('Total %', style: GoogleFonts.poppins(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w500)),
                                                const SizedBox(height: 4),
                                                Text('${percent.toStringAsFixed(0)}%', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.spaceBetween,
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: _showAddBudgetSheet,
                                          icon: Icon(Icons.add),
                                          label: Text('Add New Budget'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: theme.colorScheme.primary,
                                            foregroundColor: theme.colorScheme.onPrimary,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: _resetBudgets,
                                          icon: Icon(Icons.refresh),
                                          label: Text('Reset Budgets'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: theme.colorScheme.primary,
                                            side: BorderSide(color: theme.colorScheme.primary),
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // List of budgets by category
                                  ListView.builder(
                                    shrinkWrap: true,
                                    physics: NeverScrollableScrollPhysics(),
                                    padding: const EdgeInsets.only(bottom: 80),
                                    itemCount: categories.length,
                                    itemBuilder: (context, idx) {
                                      final cat = categories[idx];
                                      final spent = transactions
                                          .where((tx) =>
                                              tx.category == cat.name &&
                                              tx.type == cat.type &&
                                              tx.date.year == now.year &&
                                              tx.date.month == now.month)
                                          .fold(0.0, (sum, tx) => sum + tx.amount);
                                      final limit = cat.limit ?? 0;
                                      print('DEBUG: Category ${cat.name} - limit: ${cat.limit}, displayed limit: $limit');
                                      final percentSpent = limit > 0 ? (spent / limit * 100).clamp(0, 999) : 0;
                                      Color barColor;
                                      if (cat.type == 'Income') {
                                        barColor = Colors.green[600]!;
                                      } else if (cat.type == 'Expense') {
                                        if (percentSpent < 80) {
                                          barColor = Colors.blue[600]!;
                                        } else if (percentSpent < 100) {
                                          barColor = Colors.orange[700]!;
                                        } else {
                                          barColor = Colors.red[700]!;
                                        }
                                      } else {
                                        barColor = Colors.blueGrey;
                                      }
                                      final isExpanded = _expandedBudgets[cat.id] ?? false;
                                      final txsForBudget = transactions
                                          .where((tx) =>
                                              tx.category == cat.name &&
                                              tx.type == cat.type &&
                                              tx.date.year == now.year &&
                                              tx.date.month == now.month)
                                          .toList();
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                                        child: Stack(
                                          children: [
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(16),
                                              child: BackdropFilter(
                                                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(16),
                                                    gradient: LinearGradient(
                                                      colors: theme.brightness == Brightness.dark
                                                          ? [theme.cardColor.withOpacity(0.85), theme.cardColor.withOpacity(0.65)]
                                                          : [Colors.white.withOpacity(0.95), Colors.white.withOpacity(0.8)],
                                                      begin: Alignment.topLeft,
                                                      end: Alignment.bottomRight,
                                                    ),
                                                    border: Border.all(
                                                      color: theme.brightness == Brightness.dark
                                                          ? Colors.white.withOpacity(0.08)
                                                          : Colors.black.withOpacity(0.05),
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black.withOpacity(0.04),
                                                        blurRadius: 10,
                                                        offset: Offset(0, 4),
                                                      ),
                                                    ],
                                                  ),
                                                  height: null,
                                                  width: double.infinity,
                                                ),
                                              ),
                                            ),
                                            // Left border strip indicating status color
                                            Positioned(
                                              left: 0,
                                              top: 0,
                                              bottom: 0,
                                              child: Container(
                                                width: 5,
                                                decoration: BoxDecoration(
                                                  color: barColor,
                                                  borderRadius: const BorderRadius.only(
                                                    topLeft: Radius.circular(16),
                                                    bottomLeft: Radius.circular(16),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Material(
                                              color: Colors.transparent,
                                              child: InkWell(
                                                borderRadius: BorderRadius.circular(16),
                                                onTap: () {
                                                  setState(() {
                                                    _expandedBudgets[cat.id] = !isExpanded;
                                                  });
                                                },
                                                child: Padding(
                                                  padding: const EdgeInsets.fromLTRB(21.0, 16.0, 16.0, 16.0),
                                                  child: Column(
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Icon(
                                                            Category.getIconForCategory(cat.name),
                                                            color: barColor,
                                                            size: 22,
                                                          ),
                                                          const SizedBox(width: 12),
                                                          Expanded(
                                                            child: Row(
                                                              children: [
                                                                Flexible(
                                                                  child: Text(
                                                                    cat.name,
                                                                    style: GoogleFonts.poppins(
                                                                      fontWeight: FontWeight.w600,
                                                                      fontSize: 16,
                                                                      color: theme.brightness == Brightness.dark ? theme.textTheme.titleLarge?.color : Colors.black87,
                                                                    ),
                                                                    overflow: TextOverflow.ellipsis,
                                                                  ),
                                                                ),
                                                                const SizedBox(width: 8),
                                                                _buildStatusBadge(percentSpent.toDouble(), cat.type, theme),
                                                              ],
                                                            ),
                                                          ),
                                                          IconButton(
                                                            icon: Icon(Icons.edit, color: theme.brightness == Brightness.dark ? Colors.blue[300] : Colors.blue[800]),
                                                            onPressed: () => _showEditLimitSheet(cat),
                                                          ),
                                                          AnimatedRotation(
                                                            turns: isExpanded ? 0.5 : 0.0,
                                                            duration: Duration(milliseconds: 200),
                                                            child: Icon(Icons.keyboard_arrow_down, color: barColor),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Row(
                                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                        children: [
                                                          Builder(
                                                            builder: (context) {
                                                              final convertedLimit = currencyProvider.convert(limit);
                                                              print('DEBUG: Displaying limit for ${cat.name} - original: $limit, converted: $convertedLimit, currency: ${currencyProvider.currency}');
                                                              return Text(
                                                                '${currencyProvider.currencySymbol}${currencyProvider.convert(spent).toStringAsFixed(0)} / ${currencyProvider.currencySymbol}${convertedLimit.toStringAsFixed(0)}',
                                                                style: GoogleFonts.poppins(
                                                                  fontSize: 14,
                                                                  color: theme.brightness == Brightness.dark ? theme.textTheme.bodyLarge?.color : Colors.black87,
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                          Text(
                                                            '${percentSpent.toStringAsFixed(0)}%',
                                                            style: GoogleFonts.poppins(
                                                              fontWeight: FontWeight.w500,
                                                              color: cat.type == 'Income' ? (theme.brightness == Brightness.dark ? Colors.green[400] : Colors.green[700]) : barColor,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 8),
                                                      LinearProgressIndicator(
                                                        value: limit > 0 ? (spent / limit).clamp(0, 1) : 0,
                                                        minHeight: 8,
                                                        backgroundColor: theme.colorScheme.background.withOpacity(0.15),
                                                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                                                      ),
                                                      if (percentSpent >= 80)
                                                        Padding(
                                                          padding: const EdgeInsets.only(top: 8.0),
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.warning, color: barColor, size: 18),
                                                              const SizedBox(width: 6),
                                                              Expanded(
                                                                child: Text(
                                                                  'You have spent ${percentSpent.toStringAsFixed(0)}% of your ${cat.name} budget this month!',
                                                                  style: GoogleFonts.poppins(
                                                                    color: barColor,
                                                                    fontSize: 13,
                                                                    fontWeight: FontWeight.w500,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      // Dropdown for transactions
                                                      if (isExpanded)
                                                        Padding(
                                                          padding: const EdgeInsets.only(top: 8.0),
                                                          child: Column(
                                                            crossAxisAlignment: CrossAxisAlignment.start,
                                                            children: [
                                                              Text('Transactions:', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14, color: theme.textTheme.titleLarge?.color)),
                                                              if (txsForBudget.isEmpty)
                                                                Padding(
                                                                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                                                                  child: Text('No transactions for this category this month.', style: GoogleFonts.poppins(fontSize: 13, color: theme.textTheme.bodyMedium?.color)),
                                                                ),
                                                              ...txsForBudget.map((tx) => ListTile(
                                                                    dense: true,
                                                                    contentPadding: EdgeInsets.zero,
                                                                    leading: Icon(
                                                                      cat.type == 'Income' ? Icons.arrow_downward : Icons.arrow_upward,
                                                                      color: cat.type == 'Income'
                                                                          ? (theme.brightness == Brightness.dark ? Colors.green[400] : Colors.green[700])
                                                                          : (theme.brightness == Brightness.dark ? Colors.red[400] : Colors.red[700]),
                                                                      size: 20,
                                                                    ),
                                                                    title: Text(
                                                                      tx.description,
                                                                      style: GoogleFonts.poppins(
                                                                        fontSize: 14,
                                                                        color: theme.brightness == Brightness.dark ? theme.textTheme.bodyLarge?.color : Colors.black87,
                                                                      ),
                                                                    ),
                                                                    subtitle: Text(
                                                                      '${tx.date.day}/${tx.date.month}/${tx.date.year}',
                                                                      style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500]),
                                                                    ),
                                                                    trailing: Text(
                                                                      '${cat.type == 'Income' ? '+' : '-'}${currencyProvider.currencySymbol}${currencyProvider.convert(tx.amount).toStringAsFixed(0)}',
                                                                      style: GoogleFonts.poppins(
                                                                        color: cat.type == 'Income'
                                                                            ? (theme.brightness == Brightness.dark ? Colors.green[400] : Colors.green[700])
                                                                            : (theme.brightness == Brightness.dark ? Colors.red[400] : Colors.red[700]),
                                                                        fontWeight: FontWeight.w600,
                                                                        fontSize: 14,
                                                                      ),
                                                                    ),
                                                                  )),
                                                            ],
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAddBudgetSheet() {
    final _nameController = TextEditingController();
    final _limitController = TextEditingController();
    String _type = _selectedType;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
        return Padding(
          padding: EdgeInsets.only(
            top: 24.0,
            left: 24.0,
            right: 24.0,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create New Budget', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Category Name',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('Type:', style: GoogleFonts.poppins()),
                    const SizedBox(width: 12),
                    StatefulBuilder(
                      builder: (context, setDialogState) {
                        return DropdownButton<String>(
                          value: _type,
                          items: ['Expense', 'Income'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() {
                                _type = val;
                              });
                            }
                          },
                        );
                      }
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _limitController,
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    if (currencyProvider.currency == 'VND') {
                      String raw = value.replaceAll('.', '');
                      if (raw.isEmpty) {
                        _limitController.text = '';
                        _limitController.selection = TextSelection.collapsed(offset: 0);
                        return;
                      }
                      final formatted = CurrencyProvider.formatVND(int.parse(raw));
                      _limitController.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(offset: formatted.length),
                      );
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Limit',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    suffixText: currencyProvider.currencySymbol,
                    hintText: currencyProvider.currency == 'VND' ? '1.000' : '1',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel', style: GoogleFonts.poppins()),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final newCategoryName = _nameController.text.trim();
                        String valueStr = _limitController.text.replaceAll('.', '');
                        double? limit = double.tryParse(valueStr);
                        
                        if (newCategoryName.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Please enter a category name.')),
                          );
                          return;
                        }
                        
                        if (limit == null || limit <= 0) {
                          // If empty, use default
                          if (_limitController.text.isEmpty) {
                            limit = currencyProvider.currency == 'VND' ? 1000 : 1;
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Please enter a valid positive number.')),
                            );
                            return;
                          }
                        }
                        
                        final limitInBase = currencyProvider.convertToBase(limit);
                        print('DEBUG: Creating budget with limit: $limit, limitInBase: $limitInBase, current currency: ${currencyProvider.currency}');
                        final newCategory = Category(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          userId: FirebaseAuth.instance.currentUser!.uid,
                          name: newCategoryName,
                          type: _type,
                          createdAt: DateTime.now(),
                          limit: limitInBase, // Store in base currency
                          icon: Category.getIconForCategory(newCategoryName),
                        );
                        print('DEBUG: New category limit: ${newCategory.limit}');
                        print('DEBUG: Category toMap: ${newCategory.toMap()}');
                        await _firebaseService.addCategory(newCategory);
                        if (mounted) {
                          Navigator.pop(context);
                          // Force refresh cache to ensure immediate UI update
                          _firebaseService.forceRefreshCache();
                          // Increment refresh key to force StreamBuilder rebuild
                          setState(() {
                            _refreshKey++;
                          });
                          // Show success message
                          MessageUtils.showSuccessMessage(context, 'Budget created successfully!');
                        }
                      },
                      child: Text('Save', style: GoogleFonts.poppins()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(double percentSpent, String type, ThemeData theme) {
    String label;
    Color badgeColor;
    Color textColor;

    if (type == 'Income') {
      label = 'Income';
      badgeColor = Colors.green.withOpacity(0.15);
      textColor = Colors.green[700]!;
    } else {
      if (percentSpent < 80) {
        label = 'Safe';
        badgeColor = Colors.blue.withOpacity(0.15);
        textColor = Colors.blue[700]!;
      } else if (percentSpent < 100) {
        label = 'Warning';
        badgeColor = Colors.orange.withOpacity(0.15);
        textColor = Colors.orange[700]!;
      } else {
        label = 'Overspent';
        badgeColor = Colors.red.withOpacity(0.15);
        textColor = Colors.red[700]!;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }
}
