import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/expense_transaction.dart';
import '../services/firebase_service.dart';
import '../models/category.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker_aapp/utils/message_utils.dart';

class AddTransactionScreen extends StatefulWidget {
  final ExpenseTransaction? transaction; // Optional: transaction to edit

  const AddTransactionScreen({super.key, this.transaction});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedType = 'Expense';
  Category? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  bool _isSubmitButtonHovered = false;
  Map<String, bool> _isCategoryChipHovered = {};
  String? _avatarUrl;
  bool _isLoadingAvatar = true;
  User? _currentUser;

  // Define text styles using Google Fonts
  TextStyle get _appBarTitle => GoogleFonts.poppins(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: Theme.of(context).appBarTheme.foregroundColor, // Adjusted for theme
  );

  TextStyle get _monthYearText => GoogleFonts.poppins(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Theme.of(context).textTheme.titleLarge?.color, // Adjusted for theme
  );

  TextStyle get _weekDayText => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Theme.of(context).textTheme.bodyMedium?.color, // Adjusted for theme
  );

  TextStyle get _dayText => GoogleFonts.poppins(
    fontSize: 14,
    color: Theme.of(context).textTheme.bodyMedium?.color, // Adjusted for theme
  );

  TextStyle get _selectedDayText => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Theme.of(context).colorScheme.onPrimary, // Adjusted for theme
  );

  TextStyle get _formLabel => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: Theme.of(context).textTheme.bodyMedium?.color, // Adjusted for theme
  );

  TextStyle get _dropdownItemText => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: Theme.of(context).textTheme.bodyMedium?.color, // Adjusted for theme
  );

  TextStyle get _buttonText => GoogleFonts.poppins(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Theme.of(context).colorScheme.onPrimary, // Adjusted for theme
  );

  // Reusable hoverable card widget
  Widget _buildHoverableCard({
    required Widget child,
    required bool isHovered,
    required Function(bool) onHoverChanged,
    Key? key,
  }) {
    return MouseRegion(
      key: key,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.identity()
          ..translate(0.0, isHovered ? -4.0 : 0.0, 0.0),
        child: child,
      ),
    );
  }

  // Common InputDecoration for all text fields and dropdowns
  InputDecoration _commonInputDecoration({
    required String labelText, 
    String? suffixText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: _formLabel,
      filled: true,
      fillColor: Theme.of(context).cardColor,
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
      suffixText: suffixText,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    _setupAvatarListener();
    if (widget.transaction != null) {
      // Pre-fill form fields if editing an existing transaction
      final transaction = widget.transaction!;
      _amountController.text = transaction.amount.toStringAsFixed(2);
      _descriptionController.text = transaction.description;
      _selectedType = transaction.type;
      _selectedDate = transaction.date;
      // You'll need to fetch the Category object based on the name
      // For now, we'll set it to null and let the user re-select or handle later.
      // _selectedCategory = transaction.category;
    }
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

  void _resetSelectedCategory() {
    setState(() {
      _selectedCategory = null;
      _isCategoryChipHovered = {};
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith( // Use copyWith to inherit and override
            colorScheme: Theme.of(context).colorScheme.copyWith( // Copy colorScheme to adjust primary
              primary: Theme.of(context).colorScheme.primary, // Use theme primary color for selected date background
              onPrimary: Theme.of(context).colorScheme.onPrimary, // Use theme onPrimary for selected date text
              onSurface: Theme.of(context).colorScheme.onSurface, // Adjust onSurface for calendar content
              surface: Theme.of(context).cardColor, // Adjust surface for calendar background
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary, // Button text color
              ),
            ),
            textTheme: TextTheme(
              bodyMedium: _dayText, // Use defined style
              labelLarge: _buttonText, // Use defined style
              titleLarge: _monthYearText, // Use defined style for month/year
              bodySmall: _weekDayText, // Use defined style for weekday
            ),
            dialogTheme: DialogThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 8,
              backgroundColor: Theme.of(context).cardColor, // Dialog background
            ),
             datePickerTheme: DatePickerThemeData(
              backgroundColor: Theme.of(context).cardColor,
              headerBackgroundColor: Theme.of(context).colorScheme.secondaryContainer, // Header background color
              headerForegroundColor: Theme.of(context).colorScheme.onSecondaryContainer, // Header foreground color
              dayStyle: _dayText,
              yearStyle: _dayText,
              weekdayStyle: _weekDayText,
              todayBackgroundColor: MaterialStateProperty.all(Theme.of(context).colorScheme.primary.withOpacity(0.2)),
              todayForegroundColor: MaterialStateProperty.all(Theme.of(context).colorScheme.primary),
              dayBackgroundColor: MaterialStateProperty.resolveWith<Color?>(
                (Set<MaterialState> states) {
                  if (states.contains(MaterialState.selected)) {
                    return Theme.of(context).colorScheme.primary;
                  }
                  return Colors.transparent;
                },
              ),
              dayForegroundColor: MaterialStateProperty.resolveWith<Color?>(
                (Set<MaterialState> states) {
                  if (states.contains(MaterialState.selected)) {
                    return Theme.of(context).colorScheme.onPrimary;
                  }
                  return Theme.of(context).textTheme.bodyMedium?.color;
                },
              ),
              yearBackgroundColor: MaterialStateProperty.all(Colors.transparent),
              yearForegroundColor: MaterialStateProperty.all(Theme.of(context).textTheme.bodyMedium?.color),
              headerHelpStyle: GoogleFonts.poppins(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSecondaryContainer,
              ),
              headerHeadlineStyle: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSecondaryContainer,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      // For editing, use the existing transaction's ID; otherwise, generate a new one.
      final String transactionId = widget.transaction?.id ?? DateTime.now().millisecondsSinceEpoch.toString();

      final transaction = ExpenseTransaction(
        id: transactionId,
        userId: _currentUser!.uid, // Ensure userId is always from current user
        amount: double.parse(_amountController.text),
        description: _descriptionController.text,
        date: _selectedDate,
        type: _selectedType,
        category: _selectedCategory?.name ?? 'Other',
      );

      try {
        if (widget.transaction == null) {
          // Add new transaction
          await _firebaseService.addTransaction(transaction);
          if (mounted) {
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/',
              (route) => false,
            );
            MessageUtils.showSuccessMessage(context, 'Transaction added successfully');
          }
        } else {
          // Update existing transaction
          await _firebaseService.updateTransaction(transaction);
          if (mounted) {
            Navigator.pop(context, 'Transaction updated successfully!'); // Return message to previous screen
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: Theme.of(context).appBarTheme.foregroundColor),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          widget.transaction == null ? 'Add Transaction' : 'Edit Transaction',
          style: _appBarTitle,
        ),
        centerTitle: false,
        elevation: 0,
        actions: [
          _isLoadingAvatar
              ? const CircularProgressIndicator(color: Colors.white) // Keep white for contrast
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: _commonInputDecoration(labelText: 'Amount', suffixText: '\$'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an amount';
                    }
                    if (double.tryParse(value) == null) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  decoration: _commonInputDecoration(labelText: 'Description'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a description';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildTypeSelection(),
                const SizedBox(height: 16),
                _buildCategoryChips(),
                const SizedBox(height: 16),
                _buildDatePickerField(context),
                const SizedBox(height: 32),
                Center(
                  child: _buildHoverableCard(
                    key: const Key('submitButton'),
                    isHovered: _isSubmitButtonHovered,
                    onHoverChanged: (isHovered) {
                      setState(() {
                        _isSubmitButtonHovered = isHovered;
                      });
                    },
                    child: ElevatedButton(
                      onPressed: _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      child: Text(
                        widget.transaction == null ? 'Add Transaction' : 'Update Transaction',
                        style: _buttonText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Type',
          style: _formLabel,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildTypeCard(
                title: 'Expense',
                icon: Icons.arrow_downward,
                isSelected: _selectedType == 'Expense',
                onTap: () {
                  setState(() {
                    _selectedType = 'Expense';
                    _resetSelectedCategory();
                  });
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildTypeCard(
                title: 'Income',
                icon: Icons.arrow_upward,
                isSelected: _selectedType == 'Income',
                onTap: () {
                  setState(() {
                    _selectedType = 'Income';
                    _resetSelectedCategory();
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeCard({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.1) : Theme.of(context).cardColor, // Use theme primary with opacity or card color
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
            width: isSelected ? 2 : 1,
          ),
        ),
        elevation: isSelected ? 4 : 2,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).iconTheme.color,
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).textTheme.bodyMedium?.color,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return StreamBuilder<List<Category>>(
      stream: _firebaseService.getCategories(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Text('Error loading categories: ${snapshot.error}', style: _formLabel.copyWith(color: Theme.of(context).colorScheme.error));
        }

        final categories = snapshot.data ?? [];
        final filteredCategories = categories.where((c) => c.type == _selectedType).toList();

        if (filteredCategories.isEmpty) {
          return Text(
            'No categories found for ${_selectedType.toLowerCase()}.',
            style: _formLabel.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Category',
              style: _formLabel,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: filteredCategories.map<Widget>((category) {
                final bool isSelected = _selectedCategory?.name == category.name;
                final bool isHovered = _isCategoryChipHovered[category.name] ?? false;

                return _buildHoverableCard(
                  key: Key(category.name),
                  isHovered: isHovered,
                  onHoverChanged: (hoverState) {
                    setState(() {
                      _isCategoryChipHovered[category.name] = hoverState;
                    });
                  },
                  child: ChoiceChip(
                    label: Text(category.name, style: GoogleFonts.poppins(fontSize: 14)),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = selected ? category : null;
                      });
                    },
                    selectedColor: Theme.of(context).colorScheme.primary, // Selected chip background
                    labelStyle: GoogleFonts.poppins(
                      color: isSelected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).textTheme.bodyMedium?.color, // Selected chip text
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    backgroundColor: Theme.of(context).cardColor, // Unselected chip background
                    side: BorderSide(color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface.withOpacity(0.5)), // Border color
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDatePickerField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Date',
          style: _formLabel,
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _selectDate(context),
          child: AbsorbPointer(
            child: TextFormField(
              controller: TextEditingController(text: DateFormat('dd MMMM yyyy').format(_selectedDate)),
              decoration: _commonInputDecoration(
                labelText: 'Select Date',
                suffixIcon: Icon(Icons.calendar_today, color: Theme.of(context).iconTheme.color),
              ),
              style: _dropdownItemText, // Text style for displayed date
            ),
          ),
        ),
      ],
    );
  }
} 