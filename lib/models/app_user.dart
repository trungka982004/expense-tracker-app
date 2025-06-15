class AppUser {
  final String uid;
  final String username;
  final String email;
  final String? phone;
  final String? avatarUrl;

  AppUser({
    required this.uid,
    required this.username,
    required this.email,
    this.phone,
    this.avatarUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'username': username,
      'email': email,
      'phone': phone,
      'avatarUrl': avatarUrl,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['uid'] as String,
      username: map['username'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String?,
      avatarUrl: map['avatarUrl'] as String?,
    );
  }
} 