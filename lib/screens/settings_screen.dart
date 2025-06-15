import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Import Google Fonts
import 'package:expense_tracker_aapp/widgets/profile_edit_drawer.dart'; // Adjust the import path as necessary
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'change_password_screen.dart';
import 'package:expense_tracker_aapp/utils/message_utils.dart'; // Import MessageUtils
import 'package:provider/provider.dart';
import 'package:expense_tracker_aapp/theme/theme_manager.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Map<String, bool> _isSettingItemHovered = {};
  String _username = '';
  String _email = '';
  bool _isLoadingUserData = true;
  

  @override
  void initState() {
    super.initState();
    _fetchUserData();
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
        title,
        style: _sectionTitle,
      ),
    );
  }

  // Build profile section
  Widget _buildProfileSection() {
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
                  child: Icon(
                    Icons.person,
                    size: 30,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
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
                          onSave: (String newUsername, String newEmail, String? newAvatarUrl) {
                            if (mounted) {
                              setState(() {
                                _username = newUsername;
                                _email = newEmail;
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

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context); // Directly get ThemeManager

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: Text(
          'Settings',
          style: _appBarTitle,
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: _isLoadingUserData
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _buildSectionHeader('Profile'),
                _buildProfileSection(),
                _buildSectionHeader('Account'),
                _buildHoverableItem(
                  itemKey: 'changePassword',
                  onHoverChanged: (isHovered) {
                    setState(() {
                      _isSettingItemHovered['changePassword'] = isHovered;
                    });
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    elevation: 2,
                    color: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(Icons.lock, color: Theme.of(context).colorScheme.primary),
                      title: Text(
                        'Change Password',
                        style: _listItemTitle,
                      ),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ChangePasswordScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // New section for App Preferences including Dark Mode toggle
                _buildSectionHeader('App Preferences'),
                _buildHoverableItem(
                  itemKey: 'darkMode',
                  onHoverChanged: (isHovered) {
                    setState(() {
                      _isSettingItemHovered['darkMode'] = isHovered;
                    });
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    elevation: 2,
                    color: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(
                        themeManager.themeMode == ThemeMode.dark
                            ? Icons.dark_mode
                            : Icons.light_mode,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(
                        'Dark Mode',
                        style: _listItemTitle,
                      ),
                      trailing: Switch(
                        value: themeManager.themeMode == ThemeMode.dark,
                        onChanged: (newValue) {
                          themeManager.toggleTheme(newValue);
                        },
                        activeColor: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                _buildSectionHeader('Support'),
                _buildHoverableItem(
                  itemKey: 'help',
                  onHoverChanged: (isHovered) {
                    setState(() {
                      _isSettingItemHovered['help'] = isHovered;
                    });
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    elevation: 2,
                    color: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(Icons.help_outline, color: Theme.of(context).colorScheme.primary),
                      title: Text(
                        'Help & Feedback',
                        style: _listItemTitle,
                      ),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                      onTap: () {
                        _showHelpFeedbackDialog();
                      },
                    ),
                  ),
                ),
                _buildHoverableItem(
                  itemKey: 'privacyPolicy',
                  onHoverChanged: (isHovered) {
                    setState(() {
                      _isSettingItemHovered['privacyPolicy'] = isHovered;
                    });
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    elevation: 2,
                    color: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(Icons.privacy_tip, color: Theme.of(context).colorScheme.primary),
                      title: Text(
                        'Privacy Policy',
                        style: _listItemTitle,
                      ),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                      onTap: () {
                        // Implement navigation or action for Privacy Policy
                      },
                    ),
                  ),
                ),
                _buildHoverableItem(
                  itemKey: 'termsOfService',
                  onHoverChanged: (isHovered) {
                    setState(() {
                      _isSettingItemHovered['termsOfService'] = isHovered;
                    });
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    elevation: 2,
                    color: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(Icons.gavel, color: Theme.of(context).colorScheme.primary),
                      title: Text(
                        'Terms of Service',
                        style: _listItemTitle,
                      ),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                      onTap: () {
                        // Implement navigation or action for Terms of Service
                      },
                    ),
                  ),
                ),
                _buildSectionHeader('Danger Zone'),
                _buildHoverableItem(
                  itemKey: 'deleteAccount',
                  onHoverChanged: (isHovered) {
                    setState(() {
                      _isSettingItemHovered['deleteAccount'] = isHovered;
                    });
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    elevation: 2,
                    color: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(Icons.delete_forever, color: Theme.of(context).colorScheme.error),
                      title: Text(
                        'Delete Account',
                        style: _listItemTitle.copyWith(color: Theme.of(context).colorScheme.error),
                      ),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                      onTap: () async {
                        final confirmDelete = await MessageUtils.showConfirmationDialog(
                          context,
                          'Delete Account',
                          'Are you sure you want to delete your account? This action cannot be undone.',
                        );
                        if (confirmDelete) {
                          MessageUtils.showSuccessMessage(context, 'Account deletion initiated.');
                        }
                      },
                    ),
                  ),
                ),
                // Logout Section (moved to be consistent with others)
                _buildSectionHeader('Logout'),
                 _buildHoverableItem(
                  itemKey: 'logout',
                  onHoverChanged: (isHovered) {
                    setState(() {
                      _isSettingItemHovered['logout'] = isHovered;
                    });
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    elevation: 2,
                    color: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
                      title: Text(
                        'Logout',
                        style: _listItemTitle.copyWith(color: Theme.of(context).colorScheme.error),
                      ),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).iconTheme.color),
                      onTap: () async {
                        final bool? confirmLogout = await MessageUtils.showConfirmationDialog(
                          context,
                          'Logout',
                          'Are you sure you want to logout?'
                        );

                        if (confirmLogout == true) {
                          try {
                            await FirebaseAuth.instance.signOut();
                            if (mounted) {
                              MessageUtils.showSuccessMessage(context, 'Logged out successfully!');
                              Navigator.pushReplacementNamed(context, '/login');
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error logging out: $e')),
                              );
                            }
                          }
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
} 