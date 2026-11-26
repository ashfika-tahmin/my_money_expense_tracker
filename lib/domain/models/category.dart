/// Domain model representing a transaction category.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    this.parentId,
    this.iconCodePoint,
    this.colorValue,
  });

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      type: TransactionType.values.byName(map['type'] as String),
      parentId: map['parent_id'] as String?,
      iconCodePoint: map['icon_code_point'] as int?,
      colorValue: map['color_value'] as int?,
    );
  }

  final String id;
  final String name;
  final TransactionType type;
  final String? parentId; // null = top-level category
  final int? iconCodePoint;
  final int? colorValue;

  bool get isSubCategory => parentId != null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'parent_id': parentId,
      'icon_code_point': iconCodePoint,
      'color_value': colorValue,
    };
  }

  Category copyWith({
    String? id,
    String? name,
    TransactionType? type,
    String? parentId,
    int? iconCodePoint,
    int? colorValue,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      parentId: parentId ?? this.parentId,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Category && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The type of a transaction or category.
enum TransactionType { income, expense, other }

extension TransactionTypeLabel on TransactionType {
  String get label {
    return switch (this) {
      TransactionType.income => 'Income',
      TransactionType.expense => 'Expense',
      TransactionType.other => 'Other',
    };
  }
}
