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
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Edit Profile',
              style: _drawerTitle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // Avatar Selection
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                    backgroundImage: _imageBytes != null
                        ? MemoryImage(_imageBytes!)
                        : ImageUtils.getImageProvider(_selectedAvatarUrl),
                    child: _imageBytes == null && _selectedAvatarUrl == null
                        ? Icon(
                            Icons.person,
                            size: 60,
                            color: Theme.of(context).colorScheme.primary,
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(Icons.camera_alt, color: Theme.of(context).colorScheme.onPrimary),
                        onPressed: _pickImage,
                      ),
                    ),
                  ),
                  if (_selectedAvatarUrl != null || _imageBytes != null)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: Icon(Icons.close, color: Theme.of(context).colorScheme.onError, size: 18),
                          onPressed: () {
                            setState(() {
                              _selectedAvatarUrl = null;
                              _imageBytes = null;
                            });
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _usernameController,
              decoration: _commonInputDecoration(labelText: 'Username'),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a username';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              decoration: _commonInputDecoration(labelText: 'Email'),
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
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _saveChanges,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      'Save Changes',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
} 