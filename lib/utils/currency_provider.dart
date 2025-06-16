import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyProvider with ChangeNotifier {
  String _currencySymbol = '\$'; // Default to USD symbol

  String get currencySymbol => _currencySymbol;

  CurrencyProvider() {
    _loadCurrencyPreference();
  }

  Future<void> _loadCurrencyPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCurrency = prefs.getString('currency');
    if (savedCurrency == 'VND') {
      _currencySymbol = '₫';
    } else {
      _currencySymbol = '\$';
    }
    notifyListeners();
  }

  Future<void> setCurrency(String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', currency);
    if (currency == 'VND') {
      _currencySymbol = '₫';
    } else {
      _currencySymbol = '\$';
    }
    notifyListeners();
  }
} 