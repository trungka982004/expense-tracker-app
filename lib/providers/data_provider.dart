import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/expense_transaction.dart';
import '../models/category.dart';
import '../services/firebase_service.dart';

class DataProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  
  List<Category> _categories = [];
  List<ExpenseTransaction> _transactions = [];
  bool _isLoading = false;
  String? _error;
  
  // Getters
  List<Category> get categories => _categories;
  List<ExpenseTransaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Filtered getters for better performance
  List<Category> getExpenseCategories() => 
      _categories.where((c) => c.type == 'Expense').toList();
  
  List<Category> getIncomeCategories() => 
      _categories.where((c) => c.type == 'Income').toList();
  
  List<ExpenseTransaction> getTransactionsForMonth(DateTime month) {
    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0);
    
    return _transactions.where((tx) =>
        tx.date.isAfter(startOfMonth.subtract(const Duration(days: 1))) &&
        tx.date.isBefore(endOfMonth.add(const Duration(days: 1)))
    ).toList();
  }
  
  List<ExpenseTransaction> getTransactionsByType(String type) =>
      _transactions.where((tx) => tx.type == type).toList();
  
  // Initialize data streams
  void initializeStreams() {
    _isLoading = true;
    notifyListeners();
    
    // Listen to categories
    _firebaseService.getCategories().listen(
      (categories) {
        _categories = categories;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        _error = error.toString();
        _isLoading = false;
        notifyListeners();
      }
    );
    
    // Listen to transactions
    _firebaseService.getTransactions().listen(
      (transactions) {
        _transactions = transactions;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        _error = error.toString();
        _isLoading = false;
        notifyListeners();
      }
    );
  }
  
  // Calculate totals efficiently
  Map<String, double> calculateTotalsForMonth(DateTime month) {
    final monthTransactions = getTransactionsForMonth(month);
    
    double totalIncome = 0;
    double totalExpenses = 0;
    
    for (var tx in monthTransactions) {
      if (tx.type == 'Income') {
        totalIncome += tx.amount;
      } else {
        totalExpenses += tx.amount;
      }
    }
    
    return {
      'income': totalIncome,
      'expenses': totalExpenses,
      'balance': totalIncome - totalExpenses,
    };
  }
  
  // Calculate spending by category
  Map<String, double> calculateSpendingByCategory(DateTime month) {
    final monthTransactions = getTransactionsForMonth(month);
    final Map<String, double> spendingByCategory = {};
    
    for (var tx in monthTransactions) {
      if (tx.type == 'Expense') {
        spendingByCategory.update(
          tx.category,
          (value) => value + tx.amount,
          ifAbsent: () => tx.amount,
        );
      }
    }
    
    return spendingByCategory;
  }
  
  // Clear data on logout
  void clearData() {
    _categories = [];
    _transactions = [];
    _error = null;
    notifyListeners();
  }
} 