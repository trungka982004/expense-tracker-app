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
import 'dart:ui';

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
      labelStyle: _formLabel.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.8)),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface.withOpacity(0.15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.2)),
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
    final theme = Theme.of(context);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (BuildContext context, Widget? child) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Theme(
            data: theme.copyWith(
              colorScheme: theme.colorScheme.copyWith(
                surface: theme.brightness == Brightness.dark
                    ? Colors.grey[850]!.withOpacity(0.7)
                    : Colors.white.withOpacity(0.5),
                onSurface: theme.textTheme.bodyLarge?.color,
              ),
              dialogTheme: DialogThemeData(
                backgroundColor: theme.brightness == Brightness.dark
                    ? Colors.grey[850]!.withOpacity(0.7)
                    : Colors.white.withOpacity(0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: Colors.white.withOpacity(0.2)),
                ),
              ),
              datePickerTheme: DatePickerThemeData(
                headerBackgroundColor: Colors.transparent,
                headerForegroundColor: theme.textTheme.titleLarge?.color,
              ),
            ),
            child: child!,
          ),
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
    final theme = Theme.of(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.transparent, // Important for background gradient
      extendBodyBehindAppBar: true, // Allow body to extend behind app bar
      appBar: CustomAppBar(
        title: widget.transaction == null ? 'Add Transaction' : 'Edit Transaction',
        backgroundColor: Colors.transparent, // Make app bar transparent
        elevation: 0,
        showBack: true,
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: theme.brightness == Brightness.dark
                          ? [Color(0x66101A30), Colors.blue[900]!.withOpacity(0.7), Colors.blue[700]!.withOpacity(0.7)]
                          : [Colors.white.withOpacity(0.5), Colors.white.withOpacity(0.3)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Type selection (Expense/Income)
                        _buildTypeSelector(theme),
                        const SizedBox(height: 24),

                        // Amount field
                        _buildAmountField(context, currencyProvider),
                        const SizedBox(height: 24),

                        // Description field
                        _buildDescriptionField(),
                        const SizedBox(height: 24),

                        // Date picker
                        _buildDatePickerField(context),
                        const SizedBox(height: 24),

                        // Category selection
                        _buildCategorySelector(theme),
                        const SizedBox(height: 32),

                        // Submit button
                        _buildSubmitButton(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSelector(ThemeData theme) {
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

  Widget _buildAmountField(BuildContext context, CurrencyProvider currencyProvider) {
    return TextFormField(
      controller: _amountController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
      ],
      decoration: _commonInputDecoration(
        labelText: 'Amount',
        suffixText: currencyProvider.currencySymbol, // Dynamically get currency symbol
        suffixIcon: IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => _amountController.clear(),
        ),
      ),
      style: _dropdownItemText,
      onChanged: (value) {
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
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      controller: _descriptionController,
      decoration: _commonInputDecoration(labelText: 'Description'),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter a description';
        }
        return null;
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

  Widget _buildCategorySelector(ThemeData theme) {
    return StreamBuilder<List<Category>>(
      stream: _categoriesFuture?.asStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final categories = (snapshot.data ?? []).where((cat) => cat.type == _selectedType).toList();

        if (categories.isEmpty) {
          return Center(
            child: Column(
              children: [
                Text('No categories found for $_selectedType.'),
                const SizedBox(height: 8),
                _buildManageCategoriesButton(),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Category',
              style: _formLabel,
            ),
            const SizedBox(height: 16),
            _buildCategoryChips(categories),
            const SizedBox(height: 16),
            _buildManageCategoriesButton(),
          ],
        );
      },
    );
  }

  Widget _buildCategoryChips(List<Category> categories) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8.0,
      runSpacing: 8.0,
      children: categories.map((category) {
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
    );
  }

  Widget _buildSubmitButton() {
    return Center(
      child: AnimatedScaleButton(
        onTap: _submitForm,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withOpacity(0.7),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: _submitForm,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: Text(
              widget.transaction == null ? 'Add Transaction' : 'Update Transaction',
              style: _buttonText.copyWith(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManageCategoriesButton() {
    return Center(
      child: AnimatedScaleButton(
        onTap: () async {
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
        child: OutlinedButton.icon(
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
            Icons.category_outlined,
            size: 18,
          ),
          label: Text(
            'Manage Categories',
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            side: BorderSide(color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            foregroundColor: Theme.of(context).colorScheme.primary,
            backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            textStyle: _smallButtonText.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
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

class AnimatedScaleButton extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;

  const AnimatedScaleButton({
    super.key,
    required this.onTap,
    required this.child,
  });

  @override
  State<AnimatedScaleButton> createState() => _AnimatedScaleButtonState();
}

class _AnimatedScaleButtonState extends State<AnimatedScaleButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: widget.child,
      ),
    );
  }
}