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
import 'package:easy_localization/easy_localization.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Map<String, bool> _isSettingItemHovered = {};
  String _username = '';
  String _email = '';
  String? _avatarUrl;
  bool _isLoadingUserData = true;
  String _selectedCurrency = 'USD'; // Default currency
  String _selectedLanguage = 'en'; // Default language
  late SharedPreferences _prefs; // For shared preferences
  

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _initSharedPreferences(); // New initialization method
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set selected language from context.locale if not already set
    if (_selectedLanguage != context.locale.languageCode) {
      setState(() {
        _selectedLanguage = context.locale.languageCode;
      });
    }
  }

  Future<void> _initSharedPreferences() async {
    _prefs = await SharedPreferences.getInstance();
    _loadCurrencyPreference();
    _loadLanguagePreference();
  }

  void _loadCurrencyPreference() {
    setState(() {
      _selectedCurrency = _prefs.getString('currency') ?? 'USD';
    });
  }

  void _loadLanguagePreference() {
    final lang = _prefs.getString('language');
    setState(() {
      _selectedLanguage = lang ?? _selectedLanguage;
    });
  }

  Future<void> _saveCurrencyPreference(String currency) async {
    await _prefs.setString('currency', currency);
    setState(() {
      _selectedCurrency = currency;
    });
    MessageUtils.showSuccessMessage(context, 'Currency changed to $currency');
  }

  Future<void> _saveLanguagePreference(String languageCode) async {
    await _prefs.setString('language', languageCode);
    setState(() {
      _selectedLanguage = languageCode;
    });
    await context.setLocale(Locale(languageCode));
    MessageUtils.showSuccessMessage(context, languageCode == 'vi' ? 'Đã chuyển sang Tiếng Việt' : 'Switched to English');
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

  // Build section header
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, top: 24.0, bottom: 8.0),
      child: Text(
        title.tr(),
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
          title,
          style: _listItemTitle,
        ),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context); // Directly get ThemeManager

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: CustomAppBar(title: 'settings'.tr()),
      body: _isLoadingUserData
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _buildSectionHeader('profile'),
                _buildProfileSection(),
                _buildSectionHeader('account'),
                _buildSettingsListItem(
                  title: 'change_password'.tr(),
                  icon: Icons.lock,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ChangePasswordScreen(),
                      ),
                    );
                  },
                  trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                  itemKey: 'changePassword',
                ),
                // New section for App Preferences including Dark Mode toggle
                _buildSectionHeader('app_preferences'),
                _buildSettingsListItem(
                  title: 'language'.tr(),
                  icon: Icons.language,
                  onTap: () {},
                  trailing: DropdownButton<String>(
                    value: _selectedLanguage,
                    items: [
                      DropdownMenuItem(value: 'en', child: Text('english').tr()),
                      DropdownMenuItem(value: 'vi', child: Text('vietnamese').tr()),
                    ],
                    onChanged: (String? newLang) {
                      if (newLang != null) {
                        _saveLanguagePreference(newLang);
                      }
                    },
                  ),
                  itemKey: 'language',
                ),
                _buildSettingsListItem(
                  title: 'dark_mode'.tr(),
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
                  title: 'currency'.tr() + ' - $_selectedCurrency',
                  icon: Icons.currency_exchange,
                  onTap: () {},
                  trailing: Switch(
                    value: _selectedCurrency == 'VND',
                    onChanged: (bool newValue) {
                      final String currency = newValue ? 'VND' : 'USD';
                      _saveCurrencyPreference(currency);
                      Provider.of<CurrencyProvider>(context, listen: false).setCurrency(currency);
                    },
                    activeColor: Theme.of(context).colorScheme.primary,
                  ),
                  itemKey: 'currency',
                ),
                _buildSectionHeader('support'),
                _buildSettingsListItem(
                  title: 'help_feedback'.tr(),
                  icon: Icons.help_outline,
                  onTap: _showHelpFeedbackDialog,
                  trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                  itemKey: 'help',
                ),
                _buildSettingsListItem(
                  title: 'privacy_policy'.tr(),
                  icon: Icons.privacy_tip,
                  onTap: () {},
                  trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                  itemKey: 'privacyPolicy',
                ),
                _buildSettingsListItem(
                  title: 'terms_of_service'.tr(),
                  icon: Icons.gavel,
                  onTap: () {},
                  trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                  itemKey: 'termsOfService',
                ),
                _buildSectionHeader('danger_zone'),
                _buildSettingsListItem(
                  title: 'delete_account'.tr(),
                  icon: Icons.delete_forever,
                  onTap: () async {
                    final confirmDelete = await MessageUtils.showConfirmationDialog(
                      context,
                      'delete_account'.tr(),
                      'delete_account_confirm'.tr(),
                    );
                    if (confirmDelete) {
                      MessageUtils.showSuccessMessage(context, 'account_deletion_initiated'.tr());
                    }
                  },
                  trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                  itemKey: 'deleteAccount',
                ),
                // Logout Section (moved to be consistent with others)
                _buildSectionHeader('logout'),
                _buildSettingsListItem(
                  title: 'logout'.tr(),
                  icon: Icons.logout,
                  onTap: () async {
                    final bool? confirmLogout = await MessageUtils.showConfirmationDialog(
                      context,
                      'logout'.tr(),
                      'logout_confirm'.tr(),
                    );

                    if (confirmLogout == true) {
                      try {
                        await FirebaseAuth.instance.signOut();
                        if (mounted) {
                          MessageUtils.showSuccessMessage(context, 'logout_success'.tr());
                          Navigator.pushReplacementNamed(context, '/login');
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('logout_error'.tr(args: [e.toString()]))),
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
    );
  }
} 