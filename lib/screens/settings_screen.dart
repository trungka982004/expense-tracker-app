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

class _SettingsScreenState extends State<SettingsScreen> {
  String _username = '';
  String _email = '';
  String? _avatarUrl;
  bool _isLoadingUserData = true;
  String _selectedCurrency = 'USD'; // Default currency
  final Map<String, bool> _isSettingItemHovered = {};

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _initSharedPreferences();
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
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Theme.of(context).textTheme.titleSmall?.color?.withOpacity(0.7),
  );

  TextStyle get _listItemTitle => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w500,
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
      padding: const EdgeInsets.only(top: 24.0, bottom: 8.0, left: 16.0),
      child: Text(
        title.toUpperCase(),
        style: _sectionTitle,
      ),
    );
  }

  // Build profile section
  Widget _buildProfileSection() {
    final avatarUrl = Provider.of<UserProvider>(context).avatarUrl;
    return Column(
      children: [
        const SizedBox(height: 24),
        Center(
          child: CircleAvatar(
            radius: 40,
            backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
            backgroundImage: ImageUtils.getImageProvider(avatarUrl),
            child: avatarUrl == null
                ? Icon(
                    Icons.person,
                    size: 40,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            _username,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            _email,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Card(
            elevation: 2,
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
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
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person, color: Theme.of(context).iconTheme.color),
                    const SizedBox(width: 8),
                    Text(
                      'Edit Profile',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).textTheme.titleLarge?.color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  // Method for Help & Feedback dialog
  void _showHelpFeedbackDialog(BuildContext context) {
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

  void _showPrivacyPolicyDialog(BuildContext context) {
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

  void _showTermsOfServiceDialog(BuildContext context) {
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
    return _isLoadingUserData
        ? const Center(child: CircularProgressIndicator())
        : Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  SizedBox(height: MediaQuery.of(context).padding.top + kToolbarHeight),
                  _buildProfileSection(),
                  _buildSectionHeader('Preferences'),
                  _buildThemeToggle(),
                  _buildCurrencySelector(),
                  _buildSectionHeader('Account'),
                  _buildSettingItem(
                    icon: Icons.lock_outline,
                    title: 'Change Password',
                    itemKey: 'change_password',
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ChangePasswordScreen()),
                      );
                    },
                  ),
                  _buildSectionHeader('Support'),
                  _buildSettingItem(
                    icon: Icons.help_outline,
                    title: 'Help & Feedback',
                    itemKey: 'help',
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => _showHelpFeedbackDialog(context),
                  ),
                  _buildSettingItem(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy Policy',
                    itemKey: 'privacy',
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => _showPrivacyPolicyDialog(context),
                  ),
                  _buildSettingItem(
                    icon: Icons.gavel_outlined,
                    title: 'Terms of Service',
                    itemKey: 'terms',
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => _showTermsOfServiceDialog(context),
                  ),
                  _buildSectionHeader('Danger Zone'),
                  _buildSettingItem(
                    icon: Icons.delete_forever_outlined,
                    title: 'Delete Account',
                    itemKey: 'delete',
                    textColor: Theme.of(context).colorScheme.error,
                    trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).colorScheme.error),
                    onTap: () async {
                      final confirm = await MessageUtils.showConfirmationDialog(
                        context,
                        'Delete Account?',
                        'This action is permanent and cannot be undone. All your data will be lost.',
                      );
                      if (confirm) {
                        MessageUtils.showSuccessMessage(context, 'Account deletion requested.');
                        // Implement deletion logic here
                      }
                    },
                  ),
                  _buildSettingItem(
                    icon: Icons.logout,
                    title: 'Logout',
                    itemKey: 'logout',
                    textColor: Theme.of(context).colorScheme.error,
                    trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).colorScheme.error),
                    onTap: () async {
                      await FirebaseAuth.instance.signOut();
                      Navigator.of(context).pushNamedAndRemoveUntil('/login', (Route<dynamic> route) => false);
                    },
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          );
  }

  Widget _buildThemeToggle() {
    final themeManager = Provider.of<ThemeManager>(context);
    return _buildSettingItem(
      icon: themeManager.themeMode == ThemeMode.dark
          ? Icons.dark_mode_outlined
          : Icons.light_mode_outlined,
      title: 'Dark Mode',
      itemKey: 'dark_mode',
      trailing: Switch(
        value: themeManager.themeMode == ThemeMode.dark,
        onChanged: (isOn) {
          themeManager.toggleTheme(isOn);
        },
        activeColor: Theme.of(context).colorScheme.primary,
      ),
      onTap: () {
        themeManager.toggleTheme(themeManager.themeMode != ThemeMode.dark);
      },
    );
  }

  Widget _buildCurrencySelector() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return _buildSettingItem(
      icon: Icons.attach_money,
      title: 'Currency',
      itemKey: 'currency',
      trailing: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (details) {
          if (details.primaryVelocity != null) {
            if (details.primaryVelocity! > 0) {
              // Dragged right -> Select VND
              if (_selectedCurrency != 'VND') {
                _saveCurrencyPreference('VND');
                Provider.of<CurrencyProvider>(context, listen: false).setCurrency('VND');
              }
            } else if (details.primaryVelocity! < 0) {
              // Dragged left -> Select USD
              if (_selectedCurrency != 'USD') {
                _saveCurrencyPreference('USD');
                Provider.of<CurrencyProvider>(context, listen: false).setCurrency('USD');
              }
            }
          }
        },
        child: Container(
          width: 130,
          height: 38,
          decoration: BoxDecoration(
            color: isDarkMode ? Colors.black26 : Colors.grey[200],
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDarkMode ? Colors.white10 : Colors.black12,
              width: 1,
            ),
          ),
          child: Stack(
            children: [
              // Sliding animated pill background
              AnimatedAlign(
                alignment: _selectedCurrency == 'USD' 
                    ? Alignment.centerLeft 
                    : Alignment.centerRight,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                child: Padding(
                  padding: const EdgeInsets.all(2.0),
                  child: Container(
                    width: 62,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // The clickable options text
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (_selectedCurrency != 'USD') {
                          _saveCurrencyPreference('USD');
                          Provider.of<CurrencyProvider>(context, listen: false).setCurrency('USD');
                        }
                      },
                      child: Center(
                        child: Text(
                          'USD',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: _selectedCurrency == 'USD' 
                                ? Colors.white 
                                : (isDarkMode ? Colors.grey[400] : Colors.grey[700]),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (_selectedCurrency != 'VND') {
                          _saveCurrencyPreference('VND');
                          Provider.of<CurrencyProvider>(context, listen: false).setCurrency('VND');
                        }
                      },
                      child: Center(
                        child: Text(
                          'VND',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: _selectedCurrency == 'VND' 
                                ? Colors.white 
                                : (isDarkMode ? Colors.grey[400] : Colors.grey[700]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      onTap: () {
        // Toggle when tapping the whole row
        final nextCurrency = _selectedCurrency == 'USD' ? 'VND' : 'USD';
        _saveCurrencyPreference(nextCurrency);
        Provider.of<CurrencyProvider>(context, listen: false).setCurrency(nextCurrency);
      },
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String itemKey,
    Widget? trailing,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    bool isHovered = _isSettingItemHovered[itemKey] ?? false;
    return MouseRegion(
      onEnter: (_) => setState(() => _isSettingItemHovered[itemKey] = true),
      onExit: (_) => setState(() => _isSettingItemHovered[itemKey] = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.identity()..translate(0.0, isHovered ? -4.0 : 0.0),
        child: Card(
          elevation: isHovered ? 4.0 : 1.0,
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Icon(icon, color: textColor ?? Theme.of(context).iconTheme.color),
            title: Text(
              title,
              style: _listItemTitle.copyWith(color: textColor),
            ),
            trailing: trailing,
            onTap: onTap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
} 