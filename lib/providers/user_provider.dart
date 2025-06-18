import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class UserProvider extends ChangeNotifier {
  String? _avatarUrl;
  String? get avatarUrl => _avatarUrl;

  void setAvatarUrl(String? url) {
    _avatarUrl = url;
    notifyListeners();
  }

  Future<void> loadAvatarFromFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (doc.exists) {
      setAvatarUrl(doc.data()?['avatarUrl'] as String?);
    }
  }
} 