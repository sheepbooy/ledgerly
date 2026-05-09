import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String? email;
  final String? phone;
  final String displayName;
  final bool isAnonymous;
  final String? avatarUrl;
  final String preferredLanguage;
  final DateTime createdAt;
  final DateTime updatedAt;

  const User({
    required this.id,
    this.email,
    this.phone,
    required this.displayName,
    this.isAnonymous = true,
    this.avatarUrl,
    this.preferredLanguage = 'zh',
    required this.createdAt,
    required this.updatedAt,
  });

  User copyWith({
    String? id,
    String? email,
    String? phone,
    String? displayName,
    bool? isAnonymous,
    String? avatarUrl,
    String? preferredLanguage,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      displayName: displayName ?? this.displayName,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'phone': phone,
    'display_name': displayName,
    'is_anonymous': isAnonymous,
    'avatar_url': avatarUrl,
    'preferred_language': preferredLanguage,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as String,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    displayName: json['display_name'] as String,
    isAnonymous: json['is_anonymous'] as bool? ?? true,
    avatarUrl: json['avatar_url'] as String?,
    preferredLanguage: json['preferred_language'] as String? ?? 'zh',
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
  );

  @override
  List<Object?> get props => [
    id, email, phone, displayName, isAnonymous,
    avatarUrl, preferredLanguage, createdAt, updatedAt,
  ];
}
