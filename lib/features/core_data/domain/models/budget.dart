import 'package:equatable/equatable.dart';

class Budget extends Equatable {
  final String id;
  final String month; // 格式: 2024-01
  final String? categoryId; // null表示总预算
  final double amount;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Budget({
    required this.id,
    required this.month,
    this.categoryId,
    required this.amount,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
  });

  Budget copyWith({
    String? id,
    String? month,
    String? categoryId,
    double? amount,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Budget(
      id: id ?? this.id,
      month: month ?? this.month,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'month': month,
    'category_id': categoryId,
    'amount': amount,
    'user_id': userId,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
    id: json['id'] as String,
    month: json['month'] as String,
    categoryId: json['category_id'] as String?,
    amount: (json['amount'] as num).toDouble(),
    userId: json['user_id'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
  );

  @override
  List<Object?> get props => [
    id, month, categoryId, amount, userId, createdAt, updatedAt,
  ];
}
