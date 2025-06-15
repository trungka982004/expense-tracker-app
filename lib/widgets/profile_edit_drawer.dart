import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart'; // Keep Image Picker import
import 'package:flutter/foundation.dart'; // For Uint8List and kIsWeb
import '../services/firebase_service.dart'; // Import FirebaseService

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
  Uint8List? _imageBytes; // Changed from File? to Uint8List?
  String? _selectedAvatarUrl; // To hold the current/new avatar URL

  // Text styles
  TextStyle get _drawerTitle => GoogleFonts.poppins(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: Colors.blue[800],
      );

  TextStyle get _inputLabel => GoogleFonts.poppins(
        fontSize: 14,
        color: Colors.grey[700],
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
        borderSide: BorderSide(color: Colors.blue[600]!, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.blue[300]!, width: 1),
      ),
      filled: true,
      fillColor: Colors.white,
    );
  }

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.currentUsername);
    _emailController = TextEditingController(text: widget.currentEmail);
    _selectedAvatarUrl = widget.currentAvatarUrl; // Initialize with current avatar URL
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      if (kIsWeb) {
        // Read as bytes for web
        final bytes = await image.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _selectedAvatarUrl = null; // Clear existing URL if new image is picked
        });
      } else {
        // For non-web platforms, still use FileImage if you wish to support it
        // However, if the goal is strictly no firebase storage, this file will not persist.
        // If you intended to support local file storage, that needs explicit implementation.
        setState(() {
          // For now, we will treat it as a temporary display only if not web
          // If you want persistence for mobile/desktop without Firebase, it's a different task.
          _imageBytes = null; // Reset if switching from web logic
          _selectedAvatarUrl = null;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Image selected, but will not be saved without storage backend.',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              backgroundColor: Colors.orange,
            ),
          );
        });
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

      // No image upload to Firebase Storage as requested
      // If _imageBytes is present, it's for temporary display only
      // No persistent storage mechanism implemented here for the image.

      // Update email in Firebase Auth (if changed)
      if (user.email != _emailController.text) {
        await user.updateEmail(_emailController.text);
      }

      // Update user data in Firestore via FirebaseService
      // Note: avatarUrl will only update if _selectedAvatarUrl was not null (i.e. existing URL) or if newAvatarUrl was set from some other persistence mechanism.
      await FirebaseService().updateUserProfile(
        username: _usernameController.text,
        email: _emailController.text,
        avatarUrl: newAvatarUrl, // This will be null if no new image uploaded to storage
      );

      if (!mounted) return;
      widget.onSave(_usernameController.text, _emailController.text, newAvatarUrl);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to update profile: $e',
            style: GoogleFonts.poppins(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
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
        color: Colors.white,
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
                    backgroundColor: Colors.blue[200],
                    backgroundImage: _imageBytes != null
                        ? MemoryImage(_imageBytes!)
                        : (_selectedAvatarUrl != null ? NetworkImage(_selectedAvatarUrl!) : null) as ImageProvider?,
                    child: _imageBytes == null && _selectedAvatarUrl == null
                        ? Icon(
                            Icons.person,
                            size: 60,
                            color: Colors.blue[700],
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue[700],
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.camera_alt, color: Colors.white),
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
                          color: Colors.red[700],
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.white, size: 18),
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
                backgroundColor: Colors.blue[700],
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
                        color: Colors.white,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
} 