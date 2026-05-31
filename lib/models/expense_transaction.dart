import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseTransaction {
  final String id;
  final String userId;
  final double amount;
  final String description;
  final DateTime date;
  final String type; // 'Expense' or 'Income'
  final String category;
  final String? walletId;
  final String? walletName;

  ExpenseTransaction({
    required this.id,
    required this.userId,
    required this.amount,
    required this.description,
    required this.date,
    required this.type,
    required this.category,
    this.walletId,
    this.walletName,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'amount': amount,
      'description': description,
      'date': Timestamp.fromDate(date),
      'type': type,
      'category': category,
      'walletId': walletId,
      'walletName': walletName,
    };
  }

  factory ExpenseTransaction.fromMap(Map<String, dynamic> map) {
    DateTime parsedDate;
    if (map['date'] is Timestamp) {
      parsedDate = (map['date'] as Timestamp).toDate();
    } else if (map['date'] is String) {
      // Try to parse if it's a string (e.g., ISO 8601 string from older data)
      try {
        parsedDate = DateTime.parse(map['date'] as String);
      } catch (e) {
        print('Warning: Could not parse date string: ${map['date']}. Error: $e');
        parsedDate = DateTime.now(); // Fallback
      }
    } else {
      // Default to now if date is null or an unexpected type
      parsedDate = DateTime.now();
    }

    return ExpenseTransaction(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: map['userId']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      description: map['description']?.toString() ?? '',
      date: parsedDate,
      type: map['type']?.toString() ?? 'Expense',
      category: map['category']?.toString() ?? 'Other',
      walletId: map['walletId']?.toString(),
      walletName: map['walletName']?.toString(),
    );
  }
} 