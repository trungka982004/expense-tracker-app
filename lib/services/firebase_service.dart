import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/expense_transaction.dart';
import '../models/app_user.dart';
import '../models/category.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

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
      Category newCategory = Category(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        name: category['name']!,
        type: category['type']!,
        createdAt: DateTime.now(),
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

  // Categories Collection
  Future<void> addCategory(Category category) async {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    // Ensure the category has the correct user ID
    Category userCategory = Category(
      id: category.id,
      userId: userId,
      name: category.name,
      type: category.type,
      createdAt: category.createdAt,
    );

    await _firestore.collection('categories').doc(userCategory.id).set(userCategory.toMap());
  }

  Stream<List<Category>> getCategories() {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    return _firestore
        .collection('categories')
        .where('userId', isEqualTo: userId)
        .orderBy('name')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Category.fromMap(doc.data())).toList();
    });
  }

  Future<void> deleteCategory(String categoryId) async {
    await _firestore.collection('categories').doc(categoryId).delete();
  }

  Future<void> updateCategory(Category category) async {
    await _firestore.collection('categories').doc(category.id).update(category.toMap());
  }

  // Transactions Collection
  Future<void> addTransaction(ExpenseTransaction transaction) async {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    // Ensure the transaction has the correct user ID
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
  }

  Stream<List<ExpenseTransaction>> getTransactions() {
    String userId = _auth.currentUser?.uid ?? '';
    if (userId.isEmpty) throw Exception('User not authenticated');

    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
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

  Future<void> deleteTransaction(String transactionId) async {
    await _firestore.collection('transactions').doc(transactionId).delete();
  }

  Future<void> updateTransaction(ExpenseTransaction transaction) async {
    await _firestore.collection('transactions').doc(transaction.id).update(transaction.toMap());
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
} 