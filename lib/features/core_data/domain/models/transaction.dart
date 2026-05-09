import 'package:equatable/equatable.dart';

enum TransactionType {
  income,
  expense,
  transfer,
}

enum TransactionSource {
  manual,
  nlp,
  notification,
}

enum TransactionStatus {
  pending,
  confirmed,
  rejected,
}

class Location extends Equatable {
  final double latitude;
  final double longitude;
  final String? address;

  const Location({
    required this.latitude,
    required this.longitude,
    this.address,
  });

  @override
  List<Object?> get props => [latitude, longitude, address];

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
  };

  factory Location.fromJson(Map<String, dynamic> json) => Location(
    latitude: json['latitude'] as double,
    longitude: json['longitude'] as double,
    address: json['address'] as String?,
  );
}

class Transaction extends Equatable {
  final String id;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String accountId;
  final String? toAccountId; // 仅转账类型
  final String? merchant;
  final String? note;
  final List<String> tags;
  final List<String> images;
  final Location? location;
  final TransactionSource source;
  final TransactionStatus status;
  final String? auditNote;
  final String? notificationId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String userId;

  const Transaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.accountId,
    this.toAccountId,
    this.merchant,
    this.note,
    this.tags = const [],
    this.images = const [],
    this.location,
    this.source = TransactionSource.manual,
    this.status = TransactionStatus.confirmed,
    this.auditNote,
    this.notificationId,
    required this.createdAt,
    required this.updatedAt,
    required this.userId,
  });

  Transaction copyWith({
    String? id,
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? accountId,
    String? toAccountId,
    String? merchant,
    String? note,
    List<String>? tags,
    List<String>? images,
    Location? location,
    TransactionSource? source,
    TransactionStatus? status,
    String? auditNote,
    String? notificationId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
  }) {
    return Transaction(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      merchant: merchant ?? this.merchant,
      note: note ?? this.note,
      tags: tags ?? this.tags,
      images: images ?? this.images,
      location: location ?? this.location,
      source: source ?? this.source,
      status: status ?? this.status,
      auditNote: auditNote ?? this.auditNote,
      notificationId: notificationId ?? this.notificationId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'type': type.name,
    'category_id': categoryId,
    'account_id': accountId,
    'to_account_id': toAccountId,
    'merchant': merchant,
    'note': note,
    'tags': tags,
    'images': images,
    'location': location?.toJson(),
    'source': source.name,
    'status': status.name,
    'audit_note': auditNote,
    'notification_id': notificationId,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'user_id': userId,
  };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
    id: json['id'] as String,
    amount: (json['amount'] as num).toDouble(),
    type: TransactionType.values.byName(json['type'] as String),
    categoryId: json['category_id'] as String,
    accountId: json['account_id'] as String,
    toAccountId: json['to_account_id'] as String?,
    merchant: json['merchant'] as String?,
    note: json['note'] as String?,
    tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
    images: (json['images'] as List<dynamic>?)?.cast<String>() ?? [],
    location: json['location'] != null
        ? Location.fromJson(json['location'] as Map<String, dynamic>)
        : null,
    source: TransactionSource.values.byName(json['source'] as String),
    status: TransactionStatus.values.byName(json['status'] as String),
    auditNote: json['audit_note'] as String?,
    notificationId: json['notification_id'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
    userId: json['user_id'] as String,
  );

  @override
  List<Object?> get props => [
    id, amount, type, categoryId, accountId, toAccountId,
    merchant, note, tags, images, location, source, status,
    auditNote, notificationId, createdAt, updatedAt, userId,
  ];
}
