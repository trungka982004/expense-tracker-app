import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';

class CurrencyProvider with ChangeNotifier {
  String _currency = 'USD';
  
  static final Map<String, double> _rates = {
    'USD': 1.0,
    'EUR': 0.93,
    'GBP': 0.79,
    'JPY': 157.64,
    'VND': 26155.0,
  };

  static final Map<String, String> _symbols = {
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
    'JPY': '¥',
    'VND': '₫',
  };

  CurrencyProvider() {
    _loadCurrency();
  }

  String get currency => _currency;
  String get currencySymbol => _symbols[_currency] ?? '\$';

  Future<void> _loadCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    _currency = prefs.getString('currency') ?? 'USD';
    notifyListeners();
  }

  Future<void> setCurrency(String newCurrency) async {
    if (_rates.containsKey(newCurrency)) {
      _currency = newCurrency;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('currency', newCurrency);
      notifyListeners();
    }
  }

  double convert(double amountInBase) {
    return amountInBase * (_rates[_currency] ?? 1.0);
  }

  double convertToBase(double amountInCurrentCurrency) {
    return amountInCurrentCurrency / (_rates[_currency] ?? 1.0);
  }

  static String formatVND(int amount) {
    final format = NumberFormat.currency(locale: 'vi_VN', symbol: '');
    return format.format(amount).trim();
  }
}

class AnimatedScaleButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double scale;
  final Duration duration;

  const AnimatedScaleButton({
    Key? key,
    required this.child,
    required this.onTap,
    this.scale = 0.95,
    this.duration = const Duration(milliseconds: 100),
  }) : super(key: key);

  @override
  State<AnimatedScaleButton> createState() => _AnimatedScaleButtonState();
}

class _AnimatedScaleButtonState extends State<AnimatedScaleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: widget.duration,
        child: widget.child,
      ),
    );
  }
} 