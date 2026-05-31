import 'package:cloud_firestore/cloud_firestore.dart';

class Wallet {
  final String id;
  final String userId;
  final String name;
  final String type; // 'Cash', 'Bank', 'Credit Card', 'Other'
  final double balance;
  final String currency;
  final DateTime createdAt;

  Wallet({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.balance,
    required this.currency,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'type': type,
      'balance': balance,
      'currency': currency,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory Wallet.fromMap(Map<String, dynamic> map) {
    DateTime parsedDate;
    if (map['createdAt'] is Timestamp) {
      parsedDate = (map['createdAt'] as Timestamp).toDate();
    } else {
      parsedDate = DateTime.now();
    }

    return Wallet(
      id: map['id']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Unnamed Wallet',
      type: map['type']?.toString() ?? 'Cash',
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      currency: map['currency']?.toString() ?? 'USD',
      createdAt: parsedDate,
    );
  }
}
