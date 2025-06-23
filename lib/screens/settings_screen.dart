import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Import Google Fonts
import 'package:expense_tracker_aapp/widgets/profile_edit_drawer.dart'; // Adjust the import path as necessary
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'change_password_screen.dart';
import 'package:expense_tracker_aapp/utils/message_utils.dart'; // Import MessageUtils
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/theme/theme_manager.dart';
import 'package:shared_preferences/shared_preferences.dart'; // New import
import 'package:expense_tracker_aapp/utils/currency_provider.dart'; // Corrected import
import 'package:expense_tracker_aapp/utils/image_utils.dart'; // Import ImageUtils
import 'package:expense_tracker_aapp/providers/user_provider.dart';
import 'package:expense_tracker_aapp/widgets/custom_app_bar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  final Map<String, bool> _isSettingItemHovered = {};
  String _username = '';
  String _email = '';
  String? _avatarUrl;
  bool _isLoadingUserData = true;
  String _selectedCurrency = 'USD'; // Default currency
  late AnimationController _currencyIconController;
  

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _initSharedPreferences(); // New initialization method
    _currencyIconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _currencyIconController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set selected language from context.locale if not already set
    // if (_selectedLanguage != context.locale.languageCode) {
    //   setState(() {
    //     _selectedLanguage = context.locale.languageCode;
    //   });
    // }
  }

  Future<void> _initSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _loadCurrencyPreference(prefs);
  }

  void _loadCurrencyPreference(SharedPreferences prefs) {
    setState(() {
      _selectedCurrency = prefs.getString('currency') ?? 'USD';
    });
  }

  Future<void> _saveCurrencyPreference(String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', currency);
    setState(() {
      _selectedCurrency = currency;
    });
    MessageUtils.showSuccessMessage(context, 'Currency changed to $currency');
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && mounted) {
          setState(() {
            _username = doc.data()?['username'] ?? '';
            _email = doc.data()?['email'] ?? '';
            _avatarUrl = doc.data()?['avatarUrl'];
            _isLoadingUserData = false;
          });
        }
      } catch (e) {
        print('Error fetching user data: \$e');
        if (mounted) {
          setState(() {
            _isLoadingUserData = false;
          });
        }
      }
    } else if (mounted) {
      setState(() {
        _isLoadingUserData = false;
      });
    }
  }

  // Define text styles using Google Fonts for consistency
  TextStyle get _appBarTitle => GoogleFonts.poppins(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  TextStyle get _sectionTitle => GoogleFonts.poppins(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: Theme.of(context).textTheme.titleLarge?.color,
  );

  TextStyle get _listItemTitle => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: Theme.of(context).textTheme.bodyMedium?.color,
  );

  // Reusable hoverable item widget (similar to other screens)
  Widget _buildHoverableItem({
    required Widget child,
    required String itemKey,
    required Function(bool) onHoverChanged,
  }) {
    return MouseRegion(
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.identity()
          ..translate(0.0, _isSettingItemHovered[itemKey] ?? false ? -4.0 : 0.0, 0.0),
        child: child,
      ),
    );
  }

  // Helper to capitalize the first letter
  String capitalize(String s) => s.isNotEmpty ? s[0].toUpperCase() + s.substring(1) : s;

  // Build section header
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, top: 24.0, bottom: 8.0),
      child: Text(
        capitalize(title),
        style: _sectionTitle,
      ),
    );
  }

  // Build profile section
  Widget _buildProfileSection() {
    final avatarUrl = Provider.of<UserProvider>(context).avatarUrl;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 2,
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                  backgroundImage: ImageUtils.getImageProvider(avatarUrl),
                  child: avatarUrl == null
                      ? Icon(
                          Icons.person,
                          size: 30,
                          color: Theme.of(context).colorScheme.onSecondaryContainer,
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _username,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.titleLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _email,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.edit, color: Theme.of(context).colorScheme.primary),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      builder: (context) => Padding(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).viewInsets.bottom,
                        ),
                        child: ProfileEditDrawer(
                          currentUsername: _username,
                          currentEmail: _email,
                          currentAvatarUrl: _avatarUrl,
                          onSave: (String newUsername, String newEmail, String? newAvatarUrl) {
                            if (mounted) {
                              setState(() {
                                _username = newUsername;
                                _email = newEmail;
                                _avatarUrl = newAvatarUrl;
                              });
                              MessageUtils.showSuccessMessage(context, 'Profile updated successfully!');
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Method for Help & Feedback dialog
  void _showHelpFeedbackDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text(
            'Help & Feedback',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
          content: Text(
            'For support or to provide feedback, please contact us at support@expensetracker.com.',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
          actions: <Widget>[
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
              ),
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Close', style: GoogleFonts.poppins()),
            ),
          ],
        );
      },
    );
  }

  void _showPrivacyPolicyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Privacy Policy', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Introduction', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('This Privacy Policy explains how we collect, use, and protect your information when you use our app.'),
                SizedBox(height: 16),
                Text('Information Collection', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('We collect information you provide directly to us, such as when you create an account, add transactions, or contact support.'),
                SizedBox(height: 16),
                Text('Use of Information', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('We use your information to provide, maintain, and improve our services.'),
                SizedBox(height: 16),
                Text('Data Security', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('We implement reasonable security measures to protect your data.'),
                SizedBox(height: 16),
                Text('Contact', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('If you have any questions about this policy, contact us at support@expensetracker.com.'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
  }

  void _showTermsOfServiceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Terms of Service', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Acceptance of Terms', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('By using this app, you agree to these terms.'),
                SizedBox(height: 16),
                Text('User Responsibilities', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('You are responsible for maintaining the confidentiality of your account and for all activities that occur under your account.'),
                SizedBox(height: 16),
                Text('Prohibited Activities', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('You agree not to misuse the app or help anyone else do so.'),
                SizedBox(height: 16),
                Text('Changes to Terms', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('We may update these terms from time to time. Continued use of the app means you accept the new terms.'),
                SizedBox(height: 16),
                Text('Contact', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('If you have any questions about these terms, contact us at support@expensetracker.com.'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
  }

  // New Widget for Currency Selection
  Widget _buildSettingsListItem({
    required String title,
    required IconData icon,
    required Function() onTap,
    required Widget trailing,
    required String itemKey,
  }) {
    return _buildHoverableItem(
      itemKey: itemKey,
      onHoverChanged: (isHovered) {
        setState(() {
          _isSettingItemHovered[itemKey] = isHovered;
        });
      },
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(
          capitalize(title),
          style: _listItemTitle,
        ),
        trailing: trailing,
        onTap: onTap,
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

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context); // Directly get ThemeManager
    final theme = Theme.of(context);

    return Scaffold(
      appBar: CustomAppBar(title: 'SETTINGS'),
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
        child: _isLoadingUserData
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                children: [
                  _buildSectionHeader('profile'),
                  _buildProfileSection(),
                  _buildSectionHeader('account'),
                  _buildSettingsListItem(
                    title: 'change_password',
                    icon: Icons.lock,
                    onTap: () {
                      Navigator.push(
                        context,
                        _slideRoute(const ChangePasswordScreen()),
                      );
                    },
                    trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                    itemKey: 'changePassword',
                  ),
                  // New section for App Preferences including Dark Mode toggle
                  _buildSectionHeader('app_preferences'),
                  _buildSettingsListItem(
                    title: 'dark_mode',
                    icon: themeManager.themeMode == ThemeMode.dark
                        ? Icons.dark_mode
                        : Icons.light_mode,
                    onTap: () {},
                    trailing: Switch(
                      value: themeManager.themeMode == ThemeMode.dark,
                      onChanged: (isOn) {
                        themeManager.toggleTheme(isOn);
                      },
                      activeColor: Theme.of(context).colorScheme.primary,
                    ),
                    itemKey: 'theme',
                  ),
                  _buildSettingsListItem(
                    title: 'currency' + ' - $_selectedCurrency',
                    icon: Icons.currency_exchange,
                    onTap: () {},
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _currencyIconController,
                          builder: (context, child) {
                            return Transform.rotate(
                              angle: _currencyIconController.value * 2 * 3.1416,
                              child: Icon(
                                Icons.currency_exchange,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            );
                          },
                        ),
                        Switch(
                          value: _selectedCurrency == 'VND',
                          onChanged: (bool newValue) {
                            final String currency = newValue ? 'VND' : 'USD';
                            _saveCurrencyPreference(currency);
                            Provider.of<CurrencyProvider>(context, listen: false).setCurrency(currency);
                            _currencyIconController.forward(from: 0);
                          },
                          activeColor: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ),
                    itemKey: 'currency',
                  ),
                  _buildSectionHeader('support'),
                  _buildSettingsListItem(
                    title: 'help_feedback',
                    icon: Icons.help_outline,
                    onTap: _showHelpFeedbackDialog,
                    trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                    itemKey: 'help',
                  ),
                  _buildSettingsListItem(
                    title: 'privacy_policy',
                    icon: Icons.privacy_tip,
                    onTap: _showPrivacyPolicyDialog,
                    trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                    itemKey: 'privacyPolicy',
                  ),
                  _buildSettingsListItem(
                    title: 'terms_of_service',
                    icon: Icons.gavel,
                    onTap: _showTermsOfServiceDialog,
                    trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                    itemKey: 'termsOfService',
                  ),
                  _buildSectionHeader('danger_zone'),
                  _buildSettingsListItem(
                    title: 'delete_account',
                    icon: Icons.delete_forever,
                    onTap: () async {
                      final confirmDelete = await MessageUtils.showConfirmationDialog(
                        context,
                        'delete_account',
                        'delete_account_confirm',
                      );
                      if (confirmDelete) {
                        MessageUtils.showSuccessMessage(context, 'account_deletion_initiated');
                      }
                    },
                    trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                    itemKey: 'deleteAccount',
                  ),
                  // Logout Section (moved to be consistent with others)
                  _buildSectionHeader('logout'),
                  _buildSettingsListItem(
                    title: 'logout',
                    icon: Icons.logout,
                    onTap: () async {
                      final bool? confirmLogout = await MessageUtils.showConfirmationDialog(
                        context,
                        'logout',
                        'logout_confirm',
                      );

                      if (confirmLogout == true) {
                        try {
                          await FirebaseAuth.instance.signOut();
                          if (mounted) {
                            MessageUtils.showSuccessMessage(context, 'logout_success');
                            Navigator.pushReplacementNamed(context, '/login');
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('logout_error')),
                            );
                          }
                        }
                      }
                    },
                    trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                    itemKey: 'logout',
                  ),
                ],
              ),
      ),
    );
  }
} 