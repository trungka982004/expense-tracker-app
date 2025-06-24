import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Category {
  final String id;
  final String userId;
  final String name;
  final String type; // 'Expense' or 'Income'
  final DateTime createdAt;
  final double? limit;
  final IconData icon;

  Category({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.createdAt,
    this.limit,
    required this.icon,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'type': type,
      'createdAt': Timestamp.fromDate(createdAt),
      if (limit != null) 'limit': limit,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    DateTime parsedDate;
    if (map['createdAt'] is Timestamp) {
      parsedDate = (map['createdAt'] as Timestamp).toDate();
    } else if (map['createdAt'] is String) {
      try {
        parsedDate = DateTime.parse(map['createdAt'] as String);
      } catch (e) {
        print('Warning: Could not parse date string: ${map['createdAt']}. Error: $e');
        parsedDate = DateTime.now();
      }
    } else {
      parsedDate = DateTime.now();
    }

    return Category(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: map['userId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      type: map['type']?.toString() ?? 'Expense',
      createdAt: parsedDate,
      limit: map['limit'] != null ? (map['limit'] as num).toDouble() : null,
      icon: Category.getIconForCategory(map['name']?.toString() ?? ''),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Category && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  static IconData getIconForCategory(String name) {
    switch (name.toLowerCase()) {
      case 'food':
        return Icons.fastfood;
      case 'transportation':
        return Icons.commute;
      case 'shopping':
        return Icons.shopping_bag;
      case 'entertainment':
        return Icons.movie;
      case 'health':
        return Icons.favorite;
      case 'utilities':
        return Icons.lightbulb;
      case 'rent':
        return Icons.house;
      case 'salary':
        return Icons.monetization_on;
      default:
        return Icons.label;
    }
  }
} 