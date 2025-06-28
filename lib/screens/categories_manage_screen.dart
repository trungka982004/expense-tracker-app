import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firebase_service.dart';
import '../models/category.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_tracker_aapp/utils/message_utils.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/providers/user_provider.dart';
import 'package:expense_tracker_aapp/utils/image_utils.dart';
import 'package:expense_tracker_aapp/widgets/custom_app_bar.dart';
import 'package:expense_tracker_aapp/utils/currency_provider.dart';
import 'dart:ui';

class CategoriesManageScreen extends StatefulWidget {
  final bool popAfterChange;
  const CategoriesManageScreen({super.key, this.popAfterChange = false});

  @override
  State<CategoriesManageScreen> createState() => _CategoriesManageScreenState();
}

class _CategoriesManageScreenState extends State<CategoriesManageScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final TextEditingController _categoryNameController = TextEditingController();
  String _selectedType = 'Expense';
  Map<String, bool> _isCategoryItemHovered = {};
  int _refreshKey = 0;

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

  TextStyle get _appBarTitle => GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).appBarTheme.foregroundColor,
      );

  TextStyle get _appBarSubtitle => GoogleFonts.poppins(
        fontSize: 14,
        color: Theme.of(context).appBarTheme.foregroundColor,
      );

  TextStyle get _categoryNameStyle => GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).textTheme.titleMedium?.color,
      );

  TextStyle get _categoryTypeStyle => GoogleFonts.poppins(
        fontSize: 13,
        color: Theme.of(context).textTheme.bodyMedium?.color,
      );

  TextStyle get _dialogTitle => GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).textTheme.titleLarge?.color,
      );

  TextStyle get _dialogLabel => GoogleFonts.poppins(
        fontSize: 14,
        color: Theme.of(context).textTheme.bodyMedium?.color,
      );

  InputDecoration _commonInputDecoration({required String labelText}) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: _dialogLabel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
      ),
      filled: true,
      fillColor: Theme.of(context).cardColor,
    );
  }

  @override
  void dispose() {
    _categoryNameController.dispose();
    super.dispose();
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
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: CustomAppBar(
                title: 'Manage Categories',
                showBack: true,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FilterChip(
                          label: Text(
                            'Expense',
                            style: GoogleFonts.poppins(
                              color: _selectedType == 'Expense' ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).textTheme.bodyMedium?.color,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          selected: _selectedType == 'Expense',
                          onSelected: (selected) {
                            setState(() {
                              _selectedType = 'Expense';
                            });
                          },
                          backgroundColor: Theme.of(context).cardColor,
                          selectedColor: Theme.of(context).colorScheme.primary,
                          checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                          side: BorderSide(color: _selectedType == 'Expense' ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: Text(
                            'Income',
                            style: GoogleFonts.poppins(
                              color: _selectedType == 'Income' ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).textTheme.bodyMedium?.color,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          selected: _selectedType == 'Income',
                          onSelected: (selected) {
                            setState(() {
                              _selectedType = 'Income';
                            });
                          },
                          backgroundColor: Theme.of(context).cardColor,
                          selectedColor: Theme.of(context).colorScheme.primary,
                          checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                          side: BorderSide(color: _selectedType == 'Income' ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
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
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.07),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              width: double.infinity,
                              height: 56,
                            ),
                          ),
                        ),
                        TextField(
                          controller: _categoryNameController,
                          decoration: _commonInputDecoration(labelText: 'New Category Name'),
                          style: GoogleFonts.poppins(color: Theme.of(context).textTheme.bodyMedium?.color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AnimatedScaleButton(
                      onTap: () async {
                        await _addCategory();
                      },
                      child: ElevatedButton(
                        onPressed: () async {
                          await _addCategory();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Add Category',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Existing Categories',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.titleLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 16),
                    StreamBuilder<List<Category>>(
                      key: ValueKey(_refreshKey),
                      stream: _firebaseService.getCategories(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          return Center(child: Text('Error: ${snapshot.error}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)));
                        }
                        final categories = snapshot.data ?? [];
                        final filteredCategories = categories.where((c) => c.type == _selectedType).toList();

                        return filteredCategories.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 20.0),
                                  child: Text(
                                    'No ${_selectedType} categories found.',
                                    style: GoogleFonts.poppins(
                                        fontSize: 16, color: Theme.of(context).textTheme.bodyMedium?.color),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: filteredCategories.length,
                                itemBuilder: (context, index) {
                                  final category = filteredCategories[index];
                                  return Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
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
                                              borderRadius: BorderRadius.circular(12),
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
                                      MouseRegion(
                                        onEnter: (_) => setState(() => _isCategoryItemHovered[category.id] = true),
                                        onExit: (_) => setState(() => _isCategoryItemHovered[category.id] = false),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          transform: Matrix4.identity()
                                            ..translate(0.0, _isCategoryItemHovered[category.id] ?? false ? -4.0 : 0.0),
                                          child: ListTile(
                                            leading: Icon(
                                              category.type == 'Income' ? Icons.arrow_upward : Icons.arrow_downward,
                                              color: category.type == 'Income' ? Colors.green[700] : Colors.red[700],
                                            ),
                                            title: Text(
                                              category.name,
                                              style: _categoryNameStyle.copyWith(color: Theme.of(context).textTheme.titleMedium?.color),
                                            ),
                                            subtitle: Text(
                                              category.type,
                                              style: _categoryTypeStyle.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color),
                                            ),
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  icon: Icon(Icons.edit, color: Theme.of(context).iconTheme.color),
                                                  onPressed: () => _showEditCategoryDialog(category),
                                                ),
                                                IconButton(
                                                  icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
                                                  onPressed: () => _deleteCategory(context, category),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                      },
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(height: 100),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCategoryDialog,
        child: const Icon(Icons.add),
        tooltip: 'Add Category',
      ),
    );
  }

  void _showAddCategoryDialog() {
    _categoryNameController.clear();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Add New Category', style: _dialogTitle),
          content: TextField(
            controller: _categoryNameController,
            decoration: _commonInputDecoration(labelText: 'Category Name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _addCategory();
                Navigator.of(context).pop();
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _addCategory() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      MessageUtils.showSuccessMessage(context, 'User not logged in.');
      return;
    }

    final name = _categoryNameController.text.trim();
    if (name.isEmpty) {
      MessageUtils.showSuccessMessage(context, 'Category name cannot be empty.');
      return;
    }

    final newCategory = Category(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user.uid,
      name: name,
      type: _selectedType,
      createdAt: DateTime.now(),
      icon: Category.getIconForCategory(name),
    );

    try {
      await _firebaseService.addCategory(newCategory);
      if (mounted) {
        // Force refresh cache to ensure immediate UI update
        _firebaseService.forceRefreshCache();
        // Increment refresh key to force StreamBuilder rebuild
        setState(() {
          _refreshKey++;
        });
        MessageUtils.showSuccessMessage(context, 'Category added successfully!');
        _categoryNameController.clear();
        if (widget.popAfterChange) {
          Navigator.of(context).pop(true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding category: $e')),
        );
      }
    }
  }

  void _showEditCategoryDialog(Category category) {
    _categoryNameController.text = category.name;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Edit Category', style: _dialogTitle),
          content: TextField(
            controller: _categoryNameController,
            decoration: _commonInputDecoration(labelText: 'Category Name'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedName = _categoryNameController.text.trim();
                if (updatedName.isNotEmpty) {
                  final updatedCategory = Category(
                    id: category.id,
                    userId: category.userId,
                    name: updatedName,
                    type: _selectedType,
                    createdAt: category.createdAt,
                    limit: category.limit, // Preserve the limit
                    icon: Category.getIconForCategory(updatedName),
                  );
                  await _firebaseService.updateCategory(updatedCategory);
                  if (mounted) {
                    // Force refresh cache to ensure immediate UI update
                    _firebaseService.forceRefreshCache();
                    // Increment refresh key to force StreamBuilder rebuild
                    setState(() {
                      _refreshKey++;
                    });
                    MessageUtils.showSuccessMessage(context, 'Category updated successfully!');
                  }
                  Navigator.of(context).pop(true);
                } else {
                  MessageUtils.showSuccessMessage(context, 'Category name cannot be empty.');
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteCategory(BuildContext context, Category category) async {
    final bool confirmDelete = await MessageUtils.showConfirmationDialog(
      context,
      'Delete Category',
      'Are you sure you want to delete the category "${category.name}"? This action cannot be undone and will affect associated transactions.',
    );
    if (confirmDelete) {
      try {
        await _firebaseService.deleteCategory(category.id);
        if (mounted) {
          // Force refresh cache to ensure immediate UI update
          _firebaseService.forceRefreshCache();
          // Increment refresh key to force StreamBuilder rebuild
          setState(() {
            _refreshKey++;
          });
          MessageUtils.showSuccessMessage(context, 'Category deleted successfully!');
          if (widget.popAfterChange) {
            Navigator.of(context).pop(true);
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting category: $e')),
          );
        }
      }
    }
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