import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:typed_data';
import 'dart:convert';
import '../models/expense_transaction.dart';
import '../models/app_user.dart';
import '../models/category.dart';
import '../utils/image_utils.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Cache for frequently accessed data
  static List<Category>? _cachedCategories;
  static List<ExpenseTransaction>? _cachedTransactions;
  static DateTime? _lastCacheUpdate;
  static const Duration _cacheValidity = Duration(minutes: 5);

  // User Authentication and Data
  Future<UserCredential> registerUser({
    required String email,
    required String password,
    required String username,
    String? phone,
  }) async {
    try {
      print('Attempting to register user: $email');
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('User created in Firebase Auth: ${userCredential.user?.uid}');

      if (userCredential.user != null) {
        AppUser appUser = AppUser(
          uid: userCredential.user!.uid,
          username: username,
          email: email,
          phone: phone,
          avatarUrl: null, // Initialize avatarUrl as null for new users
        );
        await _firestore.collection('users').doc(userCredential.user!.uid).set(appUser.toMap());
        
        // Create default categories for the new user
        await _createDefaultCategories(userCredential.user!.uid);
        
        print('User data stored in Firestore for UID: ${userCredential.user?.uid}');
      }
      return userCredential;
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuthException during registration: code=${e.code}, message=${e.message}');
      rethrow;
    } catch (e) {
      print('Generic error during registration: $e');
      rethrow;
    }
  }

  Future<void> _createDefaultCategories(String userId) async {
    final defaultCategories = [
      {'name': 'Food', 'type': 'Expense'},
      {'name': 'Transportation', 'type': 'Expense'},
      {'name': 'Housing', 'type': 'Expense'},
      {'name': 'Utilities', 'type': 'Expense'},
      {'name': 'Entertainment', 'type': 'Expense'},
      {'name': 'Salary', 'type': 'Income'},
      {'name': 'Investments', 'type': 'Income'},
      {'name': 'Other', 'type': 'Expense'},
    ];

    for (var category in defaultCategories) {
      final categoryName = category['name']!;
      Category newCategory = Category(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        name: categoryName,
        type: category['type']!,
        createdAt: DateTime.now(),
        icon: Category.getIconForCategory(categoryName),
      );
      await _firestore.collection('categories').doc(newCategory.id).set(newCategory.toMap());
    }
  }

  Future<UserCredential> loginUser({
    required String emailOrUsername,
    required String password,
  }) async {
    try {
      // First try to login with the input as email
      try {
        return await _auth.signInWithEmailAndPassword(
          email: emailOrUsername,
          password: password,
        );
      } catch (e) {
        // If email login fails, try to find user by username
        final userQuery = await _firestore
            .collection('users')
            .where('username', isEqualTo: emailOrUsername)
            .get();

        if (userQuery.docs.isEmpty) {
          throw FirebaseAuthException(
            code: 'user-not-found',
            message: 'No user found with this username or email',
          );
        }

        // Get the email from the user document
        final userEmail = userQuery.docs.first.data()['email'] as String;
        
        // Try to login with the found email
        return await _auth.signInWithEmailAndPassword(
          email: userEmail,
          password: password,
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> updateUserProfile({
    required String username,
    required String email,
    String? avatarUrl,
  }) async {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    Map<String, dynamic> updateData = {
      'username': username,
      'email': email,
    };

    if (avatarUrl != null) {
      updateData['avatarUrl'] = avatarUrl;
    } else {
      // If avatarUrl is explicitly null, remove it from Firestore
      updateData['avatarUrl'] = FieldValue.delete();
    }

    await _firestore.collection('users').doc(userId).update(updateData);
  }

  // Avatar upload functionality - Store as base64 in Firestore (no billing required)
  Future<String> uploadAvatar(Uint8List imageBytes, String userId) async {
    try {
      print('FirebaseService: Starting avatar upload for user $userId');
      print('FirebaseService: Original image bytes length: ${imageBytes.length}');
      
      // Check if image is too large before processing
      if (!ImageUtils.isImageSizeValid(imageBytes)) {
        throw Exception('Image too large. Please select a smaller image (max 100KB).');
      }
      
      // For now, we'll use the original bytes since compression requires additional packages
      final processedBytes = imageBytes;
      print('FirebaseService: Processed image bytes length: ${processedBytes.length}');
      
      // Convert image to base64
      final String base64Image = base64Encode(processedBytes);
      print('FirebaseService: Image converted to base64, length: ${base64Image.length}');
      
      // Create a unique filename for the avatar
      final String fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      print('FirebaseService: File name: $fileName');
      
      // Store the base64 image in Firestore
      final DocumentReference avatarRef = _firestore
          .collection('avatars')
          .doc(userId);
      
      await avatarRef.set({
        'imageData': base64Image,
        'fileName': fileName,
        'uploadedAt': FieldValue.serverTimestamp(),
        'fileSize': processedBytes.length,
        'originalSize': imageBytes.length,
      });
      
      print('FirebaseService: Avatar stored in Firestore successfully');
      
      // Return a reference to the Firestore document
      return 'firestore://avatars/$userId';
    } catch (e) {
      print('FirebaseService: Error uploading avatar: $e');
      throw Exception('Failed to upload avatar: $e');
    }
  }

  // Get avatar from Firestore
  Future<String?> getAvatarFromFirestore(String userId) async {
    try {
      final DocumentSnapshot doc = await _firestore
          .collection('avatars')
          .doc(userId)
          .get();
      
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        return data['imageData'] as String?;
      }
      return null;
    } catch (e) {
      print('FirebaseService: Error getting avatar: $e');
      return null;
    }
  }

  // Delete avatar from Firestore
  Future<void> deleteAvatarFromFirestore(String userId) async {
    try {
      await _firestore
          .collection('avatars')
          .doc(userId)
          .delete();
      print('FirebaseService: Avatar deleted from Firestore');
    } catch (e) {
      print('FirebaseService: Error deleting avatar: $e');
    }
  }

  // Categories Collection
  Future<void> addCategory(Category category) async {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    Category userCategory = Category(
      id: category.id,
      userId: userId,
      name: category.name,
      type: category.type,
      createdAt: category.createdAt,
      limit: category.limit,
      icon: category.icon,
    );

    print('DEBUG: FirebaseService - Adding category: ${userCategory.name}, limit: ${userCategory.limit}');
    print('DEBUG: FirebaseService - Category toMap: ${userCategory.toMap()}');
    
    await _firestore.collection('categories').doc(userCategory.id).set(userCategory.toMap());
    _clearCache(); // Clear cache after update
  }

  // Optimized Categories Stream with caching
  Stream<List<Category>> getCategories() {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    // Return cached data if still valid
    if (_cachedCategories != null && _lastCacheUpdate != null &&
        DateTime.now().difference(_lastCacheUpdate!) < _cacheValidity) {
      return Stream.value(_cachedCategories!);
    }

    return _firestore
        .collection('categories')
        .where('userId', isEqualTo: userId)
        .orderBy('name')
        .snapshots()
        .map((snapshot) {
      final categories = snapshot.docs.map((doc) => Category.fromMap(doc.data())).toList();
      _cachedCategories = categories;
      _lastCacheUpdate = DateTime.now();
      return categories;
    });
  }

  Future<void> deleteCategory(String categoryId) async {
    await _firestore.collection('categories').doc(categoryId).delete();
    _clearCache(); // Clear cache after update
  }

  Future<void> updateCategory(Category category) async {
    await _firestore.collection('categories').doc(category.id).update(category.toMap());
    _clearCache(); // Clear cache after update
  }

  Future<void> resetAllBudgets(String type) async {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    final querySnapshot = await _firestore
        .collection('categories')
        .where('userId', isEqualTo: userId)
        .where('type', isEqualTo: type)
        .get();

    final batch = _firestore.batch();
    for (final doc in querySnapshot.docs) {
      batch.update(doc.reference, {'limit': 0.0});
    }

    await batch.commit();
  }

  // Transactions Collection
  Future<void> addTransaction(ExpenseTransaction transaction) async {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    ExpenseTransaction userTransaction = ExpenseTransaction(
      id: transaction.id,
      userId: userId,
      amount: transaction.amount,
      description: transaction.description,
      date: transaction.date,
      type: transaction.type,
      category: transaction.category,
    );

    await _firestore.collection('transactions').doc(userTransaction.id).set(userTransaction.toMap());
    _clearCache(); // Clear cache after update
  }

  // Optimized Transactions Stream with caching
  Stream<List<ExpenseTransaction>> getTransactions() {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    // Return cached data if still valid
    if (_cachedTransactions != null && _lastCacheUpdate != null &&
        DateTime.now().difference(_lastCacheUpdate!) < _cacheValidity) {
      return Stream.value(_cachedTransactions!);
    }

    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('date')
        .limit(100)
        .snapshots()
        .map((snapshot) {
      final transactions = snapshot.docs
          .map((doc) => ExpenseTransaction.fromMap(doc.data()))
          .toList();
      _cachedTransactions = transactions;
      _lastCacheUpdate = DateTime.now();
      return transactions;
    });
  }

  Future<void> deleteTransaction(String transactionId) async {
    await _firestore.collection('transactions').doc(transactionId).delete();
    _clearCache(); // Clear cache after update
  }

  Future<void> deleteTransactions(List<String> transactionIds) async {
    final batch = _firestore.batch();
    for (final id in transactionIds) {
      batch.delete(_firestore.collection('transactions').doc(id));
    }
    await batch.commit();
    _clearCache(); // Clear cache after update
  }

  Future<void> updateTransaction(ExpenseTransaction transaction) async {
    await _firestore.collection('transactions').doc(transaction.id).update(transaction.toMap());
    _clearCache(); // Clear cache after update
  }

  // Get transactions for a specific month
  Stream<List<ExpenseTransaction>> getTransactionsForMonth(DateTime month) {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0);

    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
        .snapshots()
        .map((snapshot) {
      final transactions = snapshot.docs
          .map((doc) => ExpenseTransaction.fromMap(doc.data()))
          .toList();
      // Sort in memory instead of using orderBy
      transactions.sort((a, b) => b.date.compareTo(a.date));
      return transactions;
    });
  }

  // Get transactions between specific dates
  Stream<List<ExpenseTransaction>> getTransactionsBetweenDates(
      DateTime startDate, DateTime endDate) {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .snapshots()
        .map((snapshot) {
      final transactions = snapshot.docs
          .map((doc) => ExpenseTransaction.fromMap(doc.data()))
          .toList();
      transactions.sort((a, b) => b.date.compareTo(a.date));
      return transactions;
    });
  }

  // Clear cache when data changes
  void _clearCache() {
    _cachedCategories = null;
    _cachedTransactions = null;
    _lastCacheUpdate = null;
  }

  // Public method to force refresh cache
  void forceRefreshCache() {
    _clearCache();
  }
} 