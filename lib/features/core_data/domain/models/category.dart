import 'package:equatable/equatable.dart';
import 'transaction.dart';

class Category extends Equatable {
  final String id;
  final String name;
  final String icon;
  final String color;
  final String? parentId;
  final TransactionType type;
  final bool isDefault;
  final int sortOrder;
  final String? userId;

  const Category({
    required this.id,
    required this.name,
    this.icon = '📦',
    this.color = '#9E9E9E',
    this.parentId,
    required this.type,
    this.isDefault = false,
    this.sortOrder = 0,
    this.userId,
  });

  Category copyWith({
    String? id,
    String? name,
    String? icon,
    String? color,
    String? parentId,
    TransactionType? type,
    bool? isDefault,
    int? sortOrder,
    String? userId,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      parentId: parentId ?? this.parentId,
      type: type ?? this.type,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'parent_id': parentId,
    'type': type.name,
    'is_default': isDefault,
    'sort_order': sortOrder,
    'user_id': userId,
  };

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as String,
    name: json['name'] as String,
    icon: json['icon'] as String? ?? '📦',
    color: json['color'] as String? ?? '#9E9E9E',
    parentId: json['parent_id'] as String?,
    type: TransactionType.values.byName(json['type'] as String),
    isDefault: json['is_default'] as bool? ?? false,
    sortOrder: json['sort_order'] as int? ?? 0,
    userId: json['user_id'] as String?,
  );

  @override
  List<Object?> get props => [
    id, name, icon, color, parentId, type,
    isDefault, sortOrder, userId,
  ];
}
