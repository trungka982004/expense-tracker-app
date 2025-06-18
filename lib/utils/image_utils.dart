import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ImageUtils {
  /// Validates image file size and dimensions
  static bool isValidImage(XFile image, {int maxSizeMB = 5}) {
    // For web, we can't easily check file size without reading the file
    if (kIsWeb) {
      return true;
    }
    
    final file = File(image.path);
    final sizeInBytes = file.lengthSync();
    final sizeInMB = sizeInBytes / (1024 * 1024);
    
    return sizeInMB <= maxSizeMB;
  }

  /// Shows error message for invalid images
  static String getImageValidationMessage(XFile image, {int maxSizeMB = 5}) {
    if (kIsWeb) return '';
    
    final file = File(image.path);
    final sizeInBytes = file.lengthSync();
    final sizeInMB = sizeInBytes / (1024 * 1024);
    
    if (sizeInMB > maxSizeMB) {
      return 'Image size must be less than ${maxSizeMB}MB. Current size: ${sizeInMB.toStringAsFixed(2)}MB';
    }
    
    return '';
  }

  /// Gets image source selection dialog
  static Future<ImageSource?> showImageSourceDialog(BuildContext context) {
    return showDialog<ImageSource>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Image Source'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Creates ImageProvider from base64 string
  static ImageProvider? getImageProviderFromBase64(String? base64String) {
    if (base64String == null || base64String.isEmpty) return null;
    
    try {
      final bytes = base64Decode(base64String);
      return MemoryImage(bytes);
    } catch (e) {
      print('Error creating image from base64: $e');
      return null;
    }
  }

  /// Creates ImageProvider from URL or base64
  static ImageProvider? getImageProvider(String? imageData) {
    if (imageData == null || imageData.isEmpty) return null;
    
    // Check if it's a base64 string (starts with firestore:// or is base64)
    if (imageData.startsWith('firestore://') || imageData.length > 100) {
      // Remove the firestore:// prefix if present
      final base64Data = imageData.replaceFirst('firestore://', '');
      return getImageProviderFromBase64(base64Data);
    }
    
    // Otherwise treat as network URL
    return NetworkImage(imageData);
  }
} 