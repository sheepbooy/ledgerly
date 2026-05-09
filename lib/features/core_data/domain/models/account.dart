import 'package:equatable/equatable.dart';

enum AccountType {
  bank,
  cash,
  alipay,
  wechat,
  credit,
  invest,
  lend,
  borrow,
  stored,
  custom,
}

class Account extends Equatable {
  final String id;
  final String name;
  final AccountType type;
  final double balance;
  final String currency;
  final String icon;
  final String color;
  final bool isDefault;
  final bool isArchived;
  final double? creditLimit;
  final int? billingDay;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Account({
    required this.id,
    required this.name,
    required this.type,
    this.balance = 0,
    this.currency = 'CNY',
    this.icon = '💰',
    this.color = '#4CAF50',
    this.isDefault = false,
    this.isArchived = false,
    this.creditLimit,
    this.billingDay,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
  });

  Account copyWith({
    String? id,
    String? name,
    AccountType? type,
    double? balance,
    String? currency,
    String? icon,
    String? color,
    bool? isDefault,
    bool? isArchived,
    double? creditLimit,
    int? billingDay,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      creditLimit: creditLimit ?? this.creditLimit,
      billingDay: billingDay ?? this.billingDay,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'balance': balance,
    'currency': currency,
    'icon': icon,
    'color': color,
    'is_default': isDefault,
    'is_archived': isArchived,
    'credit_limit': creditLimit,
    'billing_day': billingDay,
    'user_id': userId,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] as String,
    name: json['name'] as String,
    type: AccountType.values.byName(json['type'] as String),
    balance: (json['balance'] as num).toDouble(),
    currency: json['currency'] as String? ?? 'CNY',
    icon: json['icon'] as String? ?? '💰',
    color: json['color'] as String? ?? '#4CAF50',
    isDefault: json['is_default'] as bool? ?? false,
    isArchived: json['is_archived'] as bool? ?? false,
    creditLimit: json['credit_limit'] != null
        ? (json['credit_limit'] as num).toDouble()
        : null,
    billingDay: json['billing_day'] as int?,
    userId: json['user_id'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
  );

  @override
  List<Object?> get props => [
    id, name, type, balance, currency, icon, color,
    isDefault, isArchived, creditLimit, billingDay,
    userId, createdAt, updatedAt,
  ];
}
