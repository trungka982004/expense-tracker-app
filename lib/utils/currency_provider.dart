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

  // Format VND with dot separators (e.g., 1.000.000)
  static String formatVND(num amount) {
    final str = amount.toStringAsFixed(0);
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count == 3 && i != 0) {
        buffer.write('.');
        count = 0;
      }
    }
    return buffer.toString().split('').reversed.join();
  }
} 