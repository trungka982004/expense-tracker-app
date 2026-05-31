import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:collection/collection.dart';
import '../models/expense_transaction.dart';
import '../models/category.dart';
import '../services/firebase_service.dart';
import 'dart:async';

class AnalysisSuggestion {
  final String title;
  final String description;
  final SuggestionType type;

  AnalysisSuggestion({required this.title, required this.description, required this.type});
}

enum SuggestionType { reduction, reallocation }

enum AnalysisType { expense, income }

class AnalysisViewModel extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  bool _isLoading = true;
  String? _error;

  DateTime _selectedDate = DateTime.now();
  AnalysisType _selectedType = AnalysisType.expense;

  List<ExpenseTransaction> _allTransactions = [];
  List<Category> _allCategories = [];

  double _totalExpenseCurrentMonth = 0;
  double _totalExpenseLastMonth = 0;
  Map<String, double> _expenseByCategoryCurrentMonth = {};

  double _totalIncomeCurrentMonth = 0;
  double _totalIncomeLastMonth = 0;
  Map<String, double> _incomeByCategoryCurrentMonth = {};

  List<AnalysisSuggestion> _suggestions = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime get selectedDate => _selectedDate;
  AnalysisType get selectedType => _selectedType;

  double get totalCurrentMonth => _selectedType == AnalysisType.expense ? _totalExpenseCurrentMonth : _totalIncomeCurrentMonth;
  double get totalLastMonth => _selectedType == AnalysisType.expense ? _totalExpenseLastMonth : _totalIncomeLastMonth;
  Map<String, double> get spendingByCategoryCurrentMonth => _selectedType == AnalysisType.expense ? _expenseByCategoryCurrentMonth : _incomeByCategoryCurrentMonth;
  
  List<AnalysisSuggestion> get suggestions => _suggestions;

  AnalysisViewModel() {
    fetchDataAndAnalyze();
  }

  void changeType(AnalysisType type) {
    if (_selectedType == type) return;
    _selectedType = type;
    notifyListeners();
  }

  Future<void> changeMonth(bool isNext) async {
    _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + (isNext ? 1 : -1), 1);
    _isLoading = true;
    notifyListeners();
    // No need to fetch from firebase again, just re-analyze
    _analyzeSpending();
    if (_selectedType == AnalysisType.expense) {
      _generateSuggestions();
    } else {
      _suggestions = [];
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchDataAndAnalyze() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Fetch data concurrently
      final results = await Future.wait([
        _firebaseService.getTransactions().first,
        _firebaseService.getCategories().first,
      ]);

      _allTransactions = results[0] as List<ExpenseTransaction>;
      _allCategories = results[1] as List<Category>;

      // Perform analysis
      _analyzeSpending();
      _generateSuggestions();
      
    } catch (e) {
      _error = "Failed to load analysis data: ${e.toString()}";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _analyzeSpending() {
    final now = _selectedDate;
    final firstDayCurrentMonth = DateTime(now.year, now.month, 1);
    final lastDayCurrentMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);
    final firstDayLastMonth = DateTime(now.year, now.month - 1, 1);
    final lastDayLastMonth = DateTime(now.year, now.month, 0, 23, 59, 59, 999);

    // Filter transactions for current and last month
    final currentMonthTxs = _allTransactions.where((tx) =>
        !tx.date.isBefore(firstDayCurrentMonth) &&
        !tx.date.isAfter(lastDayCurrentMonth)).toList();

    final lastMonthTxs = _allTransactions.where((tx) =>
        !tx.date.isBefore(firstDayLastMonth) &&
        !tx.date.isAfter(lastDayLastMonth)).toList();

    final currentMonthExpenses = currentMonthTxs.where((tx) => tx.type == 'Expense').toList();
    final lastMonthExpenses = lastMonthTxs.where((tx) => tx.type == 'Expense').toList();
    final currentMonthIncomes = currentMonthTxs.where((tx) => tx.type == 'Income').toList();
    final lastMonthIncomes = lastMonthTxs.where((tx) => tx.type == 'Income').toList();

    // Calculate totals
    _totalExpenseCurrentMonth = currentMonthExpenses.fold(0.0, (sum, tx) => sum + tx.amount);
    _totalExpenseLastMonth = lastMonthExpenses.fold(0.0, (sum, tx) => sum + tx.amount);
    _totalIncomeCurrentMonth = currentMonthIncomes.fold(0.0, (sum, tx) => sum + tx.amount);
    _totalIncomeLastMonth = lastMonthIncomes.fold(0.0, (sum, tx) => sum + tx.amount);

    // Group by category for current month
    _expenseByCategoryCurrentMonth = {};
    for (var tx in currentMonthExpenses) {
      _expenseByCategoryCurrentMonth.update(
        tx.category,
        (value) => value + tx.amount,
        ifAbsent: () => tx.amount,
      );
    }

    _incomeByCategoryCurrentMonth = {};
    for (var tx in currentMonthIncomes) {
      _incomeByCategoryCurrentMonth.update(
        tx.category,
        (value) => value + tx.amount,
        ifAbsent: () => tx.amount,
      );
    }
  }

  void _generateSuggestions() {
    _suggestions = [];
    final expenseCategories = _allCategories.where((cat) => cat.type == 'Expense' && cat.limit != null && cat.limit! > 0).toList();

    List<Category> overBudget = [];
    List<Category> underused = [];

    for (var cat in expenseCategories) {
      final spent = _expenseByCategoryCurrentMonth[cat.name] ?? 0.0;
      final limit = cat.limit!;
      final percentUsed = spent / limit;

      final transactionsInCat = _allTransactions.where((tx) => tx.category == cat.name && tx.date.month == _selectedDate.month && tx.date.year == _selectedDate.year).length;

      if (percentUsed > 1.0) {
        overBudget.add(cat);
      }
      
      if (percentUsed < 0.2 && transactionsInCat < 2) {
        underused.add(cat);
        _suggestions.add(AnalysisSuggestion(
          title: "Budget Reduction?",
          description: "You're barely using the '${cat.name}' budget. Consider lowering it to save more.",
          type: SuggestionType.reduction,
        ));
      }
    }
    
    // Generate reallocation suggestions
    if (overBudget.isNotEmpty && underused.isNotEmpty) {
      final from = underused.first.name;
      final to = overBudget.first.name;
      _suggestions.add(AnalysisSuggestion(
        title: "Reallocate Budget?",
        description: "You've exceeded your $to budget. Consider reallocating funds from '$from' to balance it out.",
        type: SuggestionType.reallocation,
      ));
    }
  }

  double getSpendingPercentage(String categoryName) {
    final total = totalCurrentMonth;
    if (total == 0) return 0;
    final categorySpending = spendingByCategoryCurrentMonth[categoryName] ?? 0;
    return categorySpending / total;
  }

  Category? getCategoryByName(String name) {
    return _allCategories.firstWhereOrNull((cat) => cat.name == name);
  }
} 