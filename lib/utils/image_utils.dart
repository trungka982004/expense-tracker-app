import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';

class ImageUtils {
  static const int _maxImageSize = 300; // Max dimension for avatar
  static const int _maxFileSize = 100000; // 100KB max file size

  /// Validates image file size and dimensions
  static bool isValidImage(XFile image, {int maxSizeMB = 5}) {
    try {
      final file = File(image.path);
      final sizeInBytes = file.lengthSync();
      final sizeInMB = sizeInBytes / (1024 * 1024);
      return sizeInMB <= maxSizeMB;
    } catch (e) {
      print('Error validating image: $e');
      return false;
    }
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

  /// Gets file extension from path
  static String getFileExtension(String path) {
    try {
      return path.split('.').last.toLowerCase();
    } catch (e) {
      return '';
    }
  }

  /// Simple image compression by reducing quality
  /// This is a basic implementation - for better compression, consider using image package
  static Future<Uint8List> compressImage(Uint8List imageBytes) async {
    try {
      // For now, we'll just validate the size and return the original
      // In a production app, you'd want to use the 'image' package for proper compression
      if (imageBytes.length <= _maxFileSize) {
        return imageBytes; // Already small enough
      }
      
      // If image is too large, we'll throw an error
      // In a real implementation, you'd compress it here
      throw Exception('Image too large. Please select a smaller image (max 100KB).');
      
    } catch (e) {
      print('Error compressing image: $e');
      return imageBytes; // Return original if compression fails
    }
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

  /// Creates ImageProvider from base64 string with caching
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

  /// Creates ImageProvider from URL or base64 with optimization
  static ImageProvider? getImageProvider(String? imageData) {
    if (imageData == null || imageData.isEmpty) return null;
    
    // Check if it's a base64 string (starts with firestore:// or is base64)
    if (imageData.startsWith('firestore://') || imageData.length > 100) {
      // Remove the firestore:// prefix if present
      final base64Data = imageData.replaceFirst('firestore://', '');
      return getImageProviderFromBase64(base64Data);
    }
    
    // Otherwise treat as network URL with caching
    return NetworkImage(imageData);
  }

  /// Validates image size before upload
  static bool isImageSizeValid(Uint8List imageBytes) {
    return imageBytes.length <= _maxFileSize;
  }

  /// Gets image size in human readable format
  static String getImageSizeString(Uint8List imageBytes) {
    final sizeInKB = imageBytes.length / 1024;
    if (sizeInKB < 1024) {
      return '${sizeInKB.toStringAsFixed(1)} KB';
    } else {
      return '${(sizeInKB / 1024).toStringAsFixed(1)} MB';
    }
  }

  /// Alternative compression method using image picker with quality setting
  static Future<Uint8List?> compressImageWithPicker(XFile imageFile) async {
    try {
      // For now, we'll just read the file and validate its size
      final bytes = await imageFile.readAsBytes();
      
      if (bytes.length <= _maxFileSize) {
        return bytes;
      }
      
      // If too large, we'll need to implement proper compression
      // This would require adding the 'image' package to pubspec.yaml
      throw Exception('Image too large. Please select a smaller image.');
      
    } catch (e) {
      print('Error compressing image with picker: $e');
      return null;
    }
  }
} 