import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/expense_transaction.dart';
import '../services/firebase_service.dart';
import '../models/category.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker_aapp/utils/message_utils.dart';
import 'package:flutter/services.dart'; // Import for FilteringTextInputFormatter
import 'package:provider/provider.dart'; // New import
import 'package:expense_tracker_aapp/utils/currency_provider.dart'; // New import
import 'package:expense_tracker_aapp/utils/image_utils.dart';
import 'package:expense_tracker_aapp/providers/user_provider.dart';
import 'package:expense_tracker_aapp/widgets/custom_app_bar.dart';
import 'categories_manage_screen.dart';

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
  bool _isManageCategoriesHovered = false; // Added for manage categories button hover state
  Future<List<Category>>? _categoriesFuture;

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

  TextStyle get _smallButtonText => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Theme.of(context).colorScheme.onSecondary, // Adjusted for secondary theme
  );

  // Currency formatter for amount input
  final _currencyFormatter = NumberFormat.currency(locale: 'en_US', symbol: '\$');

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
    _categoriesFuture = _firebaseService.getCategories().first;
    if (widget.transaction != null) {
      // Pre-fill form fields if editing an existing transaction
      final transaction = widget.transaction!;
      _amountController.text = transaction.amount.toStringAsFixed(2);
      _descriptionController.text = transaction.description;
      _selectedType = transaction.type;
      _selectedDate = transaction.date;
      // Fetch the Category object based on the name
      _firebaseService.getCategories().first.then((categories) {
        setState(() {
          _selectedCategory = categories.firstWhere(
            (cat) => cat.name == transaction.category,
            orElse: () => categories.first, // Fallback to first category if not found
          );
        });
      });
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
      lastDate: DateTime(2100), // Allow future dates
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
        amount: Provider.of<CurrencyProvider>(context, listen: false).currencySymbol == '₫'
            ? double.parse(_amountController.text.replaceAll('.', ''))
            : double.parse(_amountController.text),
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

  void _clearForm() {
    setState(() {
      _amountController.clear();
      _descriptionController.clear();
      _selectedType = 'Expense';
      _selectedCategory = null;
      _selectedDate = DateTime.now();
      _isCategoryChipHovered = {};
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: CustomAppBar(
        title: widget.transaction == null ? 'Add Transaction' : 'Edit Transaction',
        showBack: true,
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
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: _commonInputDecoration(
                    labelText: 'Amount',
                    suffixText: Provider.of<CurrencyProvider>(context).currencySymbol, // Dynamically get currency symbol
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => _amountController.clear(),
                    ),
                  ),
                  style: _dropdownItemText,
                  onChanged: (value) {
                    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
                    if (currencyProvider.currencySymbol == '₫') {
                      // Remove all dots before parsing
                      String raw = value.replaceAll('.', '');
                      if (raw.isEmpty) {
                        _amountController.text = '';
                        _amountController.selection = TextSelection.collapsed(offset: 0);
                        return;
                      }
                      final formatted = CurrencyProvider.formatVND(int.parse(raw));
                      _amountController.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(offset: formatted.length),
                      );
                    }
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an amount.';
                    }
                    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
                    String raw = value;
                    if (currencyProvider.currencySymbol == '₫') {
                      raw = value.replaceAll('.', '');
                    }
                    final double? amount = double.tryParse(raw);
                    if (amount == null) {
                      return 'Please enter a valid number.';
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
                Center(
                  child: _buildTypeSelection(),
                ),
                const SizedBox(height: 16),
                Center(
                  child: _buildCategoryChips(),
                ),
                const SizedBox(height: 8),
                Center(
                  child: _buildHoverableCard(
                    isHovered: _isManageCategoriesHovered,
                    onHoverChanged: (hover) {
                      setState(() {
                        _isManageCategoriesHovered = hover;
                      });
                    },
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final changed = await Navigator.push(
                          context,
                          _slideRoute(const CategoriesManageScreen(popAfterChange: true)),
                        );
                        if (changed == true) {
                          setState(() {
                            _categoriesFuture = _firebaseService.getCategories().first;
                            _selectedCategory = null;
                          });
                        }
                      },
                      icon: Icon(
                        Icons.category,
                        size: 16,
                        color: Theme.of(context).colorScheme.onSecondary,
                      ),
                      label: Text(
                        'Manage Categories',
                        style: _smallButtonText,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.secondary,
                        foregroundColor: Theme.of(context).colorScheme.onSecondary,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _buildDatePickerField(context),
                const SizedBox(height: 32),
                Center(
                  child: AnimatedScaleButton(
                    onTap: _submitForm,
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
                SizedBox(height: MediaQuery.of(context).size.height * 0.02),
                Center(
                  child: TextButton(
                    onPressed: _clearForm,
                    child: Text(
                      'Clear Form',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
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
        Center(
          child: SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment<String>(
                value: 'Expense',
                label: Text('Expense'),
                icon: Icon(Icons.arrow_downward),
              ),
              ButtonSegment<String>(
                value: 'Income',
                label: Text('Income'),
                icon: Icon(Icons.arrow_upward),
              ),
            ],
            selected: <String>{_selectedType},
            onSelectionChanged: (Set<String> newSelection) {
              setState(() {
                _selectedType = newSelection.first;
                _resetSelectedCategory(); // Reset category when type changes
              });
            },
            style: SegmentedButton.styleFrom(
              backgroundColor: Theme.of(context).cardColor,
              selectedBackgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
              selectedForegroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).textTheme.bodyMedium?.color,
              side: BorderSide(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              textStyle: _dropdownItemText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChips() {
    return FutureBuilder<List<Category>>(
      future: _categoriesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Text('Error loading categories: ${snapshot.error}', style: _formLabel.copyWith(color: Theme.of(context).colorScheme.error));
        }

        final categories = snapshot.data ?? [];
        final filteredCategories = categories
            .where((cat) => cat.type == _selectedType)
            .toList();

        if (_selectedCategory == null && filteredCategories.isNotEmpty) {
          // Automatically select the first category if none is selected and categories are available
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _selectedCategory = filteredCategories.first;
              });
            }
          });
        }

        if (filteredCategories.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Text(
              'No categories available for this type.',
              style: GoogleFonts.poppins(color: Theme.of(context).textTheme.bodyMedium?.color),
            ),
          );
        }

        return Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8.0,
            runSpacing: 8.0,
            children: filteredCategories.map((category) {
              final bool isSelected = _selectedCategory?.id == category.id;
              final bool isHovered = _isCategoryChipHovered[category.id] ?? false;
              return _buildHoverableCard(
                key: ValueKey(category.id), // Add a unique key
                isHovered: isHovered,
                onHoverChanged: (hover) {
                  setState(() {
                    _isCategoryChipHovered[category.id] = hover;
                  });
                },
                child: FilterChip(
                  label: Text(category.name),
                  selected: isSelected,
                  onSelected: (bool selected) {
                    setState(() {
                      _selectedCategory = selected ? category : null;
                    });
                  },
                  labelStyle: GoogleFonts.poppins(
                    fontSize: 14,
                    color: isSelected
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                  selectedColor: Theme.of(context).colorScheme.primary,
                  checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                  showCheckmark: true,
                  backgroundColor: Theme.of(context).cardColor,
                  side: BorderSide(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                  ),
                ),
              );
            }).toList(),
          ),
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
                suffixIcon: Icon(Icons.calendar_today, color: Theme.of(context).colorScheme.primary),
              ),
              style: _dropdownItemText,
            ),
          ),
        ),
      ],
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