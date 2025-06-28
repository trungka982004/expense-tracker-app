import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import '../services/firebase_service.dart';
import '../utils/message_utils.dart';
import '../utils/image_utils.dart';
import 'dart:convert';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui';

class ProfileEditDrawer extends StatefulWidget {
  final String currentUsername;
  final String currentEmail;
  final String? currentAvatarUrl;
  final Function(String, String, String?) onSave;

  const ProfileEditDrawer({
    super.key,
    required this.currentUsername,
    required this.currentEmail,
    this.currentAvatarUrl,
    required this.onSave,
  });

  @override
  State<ProfileEditDrawer> createState() => _ProfileEditDrawerState();
}

class _ProfileEditDrawerState extends State<ProfileEditDrawer> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _usernameController;
  late TextEditingController _emailController;
  bool _isLoading = false;
  Uint8List? _imageBytes;
  String? _selectedAvatarUrl;
  final FirebaseService _firebaseService = FirebaseService();

  // Text styles
  TextStyle get _drawerTitle => GoogleFonts.poppins(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      );

  TextStyle get _inputLabel => GoogleFonts.poppins(
        fontSize: 14,
        color: Theme.of(context).textTheme.bodyMedium?.color,
      );

  InputDecoration _commonInputDecoration({required String labelText}) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: _inputLabel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withOpacity(0.3), width: 1),
      ),
      filled: true,
      fillColor: Theme.of(context).cardColor,
    );
  }

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.currentUsername);
    _emailController = TextEditingController(text: widget.currentEmail);
    _selectedAvatarUrl = widget.currentAvatarUrl;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    
    // Show image source selection dialog
    final ImageSource? source = await ImageUtils.showImageSourceDialog(context);

    if (source == null) return;

    try {
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );

      if (image != null) {
        // Validate image
        if (!ImageUtils.isValidImage(image)) {
          final errorMessage = ImageUtils.getImageValidationMessage(image);
          if (mounted) {
            MessageUtils.showErrorMessage(context, errorMessage);
          }
          return;
        }

        final bytes = await image.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _selectedAvatarUrl = null; // Clear existing URL when new image is picked
        });
      }
    } catch (e) {
      if (mounted) {
        MessageUtils.showErrorMessage(context, 'Failed to pick image: $e');
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      String? newAvatarUrl = _selectedAvatarUrl;

      // Test: Try to save without avatar upload first
      print('Testing profile update without avatar...');
      await _firebaseService.updateUserProfile(
        username: _usernameController.text,
        email: _emailController.text,
        avatarUrl: newAvatarUrl,
      );
      print('Profile update without avatar successful');

      // Upload new image to Firestore if selected
      if (_imageBytes != null) {
        print('Starting avatar upload to Firestore...');
        // Delete old avatar from Firestore if it exists
        if (_selectedAvatarUrl != null) {
          try {
            await _firebaseService.deleteAvatarFromFirestore(user.uid);
            print('Old avatar deleted successfully');
          } catch (e) {
            print('Failed to delete old avatar: $e');
            // Continue with upload even if deletion fails
          }
        }
        
        // Convert image to base64 and save directly in user profile
        try {
          final base64Image = base64Encode(_imageBytes!);
          print('Avatar converted to base64, length: [32m${base64Image.length}[0m');
          newAvatarUrl = base64Image;
          // Optionally, also save in avatars collection for backup/history
          await _firebaseService.uploadAvatar(_imageBytes!, user.uid);
          // Update profile again with new avatar URL (base64 string)
          await _firebaseService.updateUserProfile(
            username: _usernameController.text,
            email: _emailController.text,
            avatarUrl: newAvatarUrl,
          );
          print('Profile updated with new avatar base64 string');
        } catch (e) {
          print('Failed to upload avatar: $e');
          throw Exception('Failed to upload avatar: $e');
        }
      }

      // Update email in Firebase Auth (if changed) - using the new method
      // Temporarily commented out for testing - email updates require verification
      /*
      if (user.email != _emailController.text) {
        try {
          print('Updating email from ${user.email} to ${_emailController.text}');
          await user.verifyBeforeUpdateEmail(_emailController.text);
          print('Email update initiated successfully');
        } catch (e) {
          print('Failed to update email: $e');
          throw Exception('Failed to update email: $e');
        }
      }
      */

      if (!mounted) return;
      
      print('Calling onSave callback...');
      widget.onSave(_usernameController.text, _emailController.text, newAvatarUrl);
      // Update UserProvider for global avatar update
      Provider.of<UserProvider>(context, listen: false).setAvatarUrl(newAvatarUrl);
      MessageUtils.showSuccessMessage(context, 'Profile updated successfully!');
      Navigator.pop(context);
    } catch (e) {
      print('Error in _saveChanges: $e');
      if (!mounted) return;
      MessageUtils.showErrorMessage(context, 'Failed to update profile: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Stack(
      children: [
        // Blue frosted glass background
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.zero,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: theme.brightness == Brightness.dark
                        ? [const Color(0xFF101A30), Colors.blue[900]!, Colors.blue[700]!]
                        : [Colors.blue[100]!.withOpacity(0.7), Colors.blue[300]!.withOpacity(0.7), Colors.white.withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),
        ),
        // Centered popup card
        Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 400, // Responsive max width
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.9,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF23263A) : Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: isDark ? Colors.black.withOpacity(0.32) : Colors.black.withOpacity(0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Edit Profile',
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : theme.colorScheme.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      // Avatar Selection
                      Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircleAvatar(
                              radius: 56,
                              backgroundColor: isDark ? const Color(0xFF31344A) : theme.colorScheme.secondaryContainer,
                              backgroundImage: _imageBytes != null
                                  ? MemoryImage(_imageBytes!)
                                  : ImageUtils.getImageProvider(_selectedAvatarUrl),
                              child: _imageBytes == null && _selectedAvatarUrl == null
                                  ? Icon(
                                      Icons.person,
                                      size: 56,
                                      color: isDark ? Colors.white54 : theme.colorScheme.primary,
                                    )
                                  : null,
                            ),
                            // Remove button (red X)
                            if (_selectedAvatarUrl != null || _imageBytes != null)
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Material(
                                  color: Colors.transparent,
                                  child: Ink(
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.red.withOpacity(0.2),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () {
                                        setState(() {
                                          _selectedAvatarUrl = null;
                                          _imageBytes = null;
                                        });
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.all(6.0),
                                        child: Icon(Icons.close, color: Colors.white, size: 20),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            // Camera button (blue)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Material(
                                color: Colors.transparent,
                                child: Ink(
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.blue[300] : theme.colorScheme.primary,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: (isDark ? Colors.blue[300] : theme.colorScheme.primary)!.withOpacity(0.18),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: _pickImage,
                                    child: const Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Icon(Icons.camera_alt, color: Colors.white, size: 22),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      TextFormField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          labelText: 'Username',
                          labelStyle: GoogleFonts.poppins(color: isDark ? Colors.white70 : theme.hintColor),
                          filled: true,
                          fillColor: isDark ? const Color(0xFF23263A) : Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: isDark ? Colors.blue[300]! : theme.colorScheme.primary, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        ),
                        style: GoogleFonts.poppins(fontSize: 16, color: isDark ? Colors.white : null),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a username';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          labelText: 'Email',
                          labelStyle: GoogleFonts.poppins(color: isDark ? Colors.white70 : theme.hintColor),
                          filled: true,
                          fillColor: isDark ? const Color(0xFF23263A) : Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: isDark ? Colors.blue[300]! : theme.colorScheme.primary, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        ),
                        style: GoogleFonts.poppins(fontSize: 16, color: isDark ? Colors.white : null),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter an email';
                          }
                          if (!value.contains('@') || !value.contains('.')) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveChanges,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark ? Colors.blue[300] : theme.colorScheme.primary,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 2,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : Text(
                                  'Save Changes',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16), // Extra bottom padding
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
} 