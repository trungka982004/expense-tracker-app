import 'package:flutter/material.dart';
import 'package:expense_tracker_aapp/screens/dashboard_screen.dart';
import 'package:expense_tracker_aapp/screens/transactions_screen.dart';
import 'package:expense_tracker_aapp/screens/settings_screen.dart';
import 'package:expense_tracker_aapp/screens/budget_screen.dart';
import 'package:expense_tracker_aapp/screens/add_transaction_screen.dart';
import 'package:expense_tracker_aapp/screens/analysis_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/providers/user_provider.dart';
import 'dart:ui';
import 'package:expense_tracker_aapp/widgets/custom_app_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();
  User? _currentUser;
  final List<String> _titles = ['Dashboard', 'Transactions', 'Budgets', 'Settings'];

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

  void _navigateToTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<Widget> _buildScreens() {
    return [
      DashboardScreen(onTabChange: _navigateToTab),
      TransactionsScreen(),
      BudgetScreen(isInBottomNavigation: true),
      SettingsScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBody: true, // Allows body to extend behind the bottom navigation bar
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(
        title: _titles[_selectedIndex],
        backgroundColor: Colors.transparent,
        onAvatarTap: () => _navigateToTab(3),
        showBack: _selectedIndex != 0,
        onBack: () => _navigateToTab(0),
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
        child: PageView(
          controller: _pageController,
          onPageChanged: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          children: _buildScreens(),
        ),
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
      bottomNavigationBar: BottomAppBar(
        color: Colors.transparent,
        elevation: 0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            double barHeight = constraints.maxWidth > 600 ? 64.0 : 56.0;
            double iconSize = constraints.maxWidth > 600 ? 24.0 : 20.0;
            double fontSize = constraints.maxWidth > 600 ? 12.0 : 10.0;
            return SizedBox(
              height: barHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: theme.brightness == Brightness.dark
                                  ? [Color(0x66101A30), Colors.blue[900]!.withOpacity(0.7), Colors.blue[700]!.withOpacity(0.7)]
                                  : [Colors.blue[100]!.withOpacity(0.7), Colors.blue[300]!.withOpacity(0.7), Colors.white.withOpacity(0.7)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.07),
                                blurRadius: 12,
                                offset: Offset(0, -2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    bottom: false, // Remove bottom padding from SafeArea
                    child: Container(
                      height: barHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 2.0),
                      child: Row(
                        children: <Widget>[
                          Expanded(child: _buildNavigationItem(0, Icons.home, 'Home', iconSize, fontSize)),
                          Expanded(child: _buildNavigationItem(1, Icons.checklist, 'Transactions', iconSize, fontSize)),
                          const SizedBox(width: 32),
                          Expanded(child: _buildNavigationItem(2, Icons.account_balance, 'Budget', iconSize, fontSize)),
                          Expanded(child: _buildNavigationItem(3, Icons.settings, 'Settings', iconSize, fontSize)),
                        ],
                      ),
                    ),
                  ),
                ],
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
      onTap: () => _navigateToTab(index),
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