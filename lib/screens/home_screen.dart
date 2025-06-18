import 'package:flutter/material.dart';
import 'package:expense_tracker_aapp/screens/dashboard_screen.dart';
import 'package:expense_tracker_aapp/screens/transactions_screen.dart';
import 'package:expense_tracker_aapp/screens/settings_screen.dart';
import 'package:expense_tracker_aapp/screens/categories_manage_screen.dart';
import 'package:expense_tracker_aapp/screens/add_transaction_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/providers/user_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    // Load avatar from Firestore on app start/login
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<UserProvider>(context, listen: false).loadAvatarFromFirestore();
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<Widget> _buildScreens() {
    return [
      DashboardScreen(),
      TransactionsScreen(),
      CategoriesManageScreen(),
      SettingsScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        children: _buildScreens(),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/add_transaction');
        },
        shape: const CircleBorder(),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Responsive bottom navigation bar
            double barHeight = constraints.maxWidth > 600 ? 64.0 : 56.0;
            double iconSize = constraints.maxWidth > 600 ? 24.0 : 20.0;
            double fontSize = constraints.maxWidth > 600 ? 12.0 : 10.0;
            
            return BottomAppBar(
              color: Theme.of(context).bottomAppBarTheme.color,
              shape: const CircularNotchedRectangle(),
              notchMargin: 6.0,
              child: Container(
                height: barHeight,
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Row(
                  children: <Widget>[
                    Expanded(child: _buildNavigationItem(0, Icons.home, 'Home', iconSize, fontSize)),
                    Expanded(child: _buildNavigationItem(1, Icons.checklist, 'Transactions', iconSize, fontSize)),
                    const SizedBox(width: 32),
                    Expanded(child: _buildNavigationItem(2, Icons.category, 'Categories', iconSize, fontSize)),
                    Expanded(child: _buildNavigationItem(3, Icons.settings, 'Settings', iconSize, fontSize)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildNavigationItem(int index, IconData icon, String label, double iconSize, double fontSize) {
    final isSelected = _selectedIndex == index;
    final selectedColor = Theme.of(context).colorScheme.primary;
    final unselectedColor = Theme.of(context).colorScheme.onSurface.withOpacity(0.6);

    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: isSelected ? 6 : 4),
        decoration: BoxDecoration(
          color: isSelected ? selectedColor.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  color: isSelected ? selectedColor : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                padding: EdgeInsets.all(isSelected ? 8 : 4),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : unselectedColor,
                  size: isSelected ? iconSize + 6 : iconSize,
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: GoogleFonts.poppins(
                  color: isSelected ? selectedColor : unselectedColor,
                  fontSize: isSelected ? fontSize + 2 : fontSize,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 