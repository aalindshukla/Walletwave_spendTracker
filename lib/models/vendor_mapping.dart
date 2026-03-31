class VendorMapping {
  final int? id;
  final String vendorName;
  final String normalizedName;
  final String category;
  final int usageCount;
  final DateTime lastUsed;
  final DateTime createdAt;

  VendorMapping({
    this.id,
    required this.vendorName,
    required this.normalizedName,
    required this.category,
    this.usageCount = 1,
    DateTime? lastUsed,
    DateTime? createdAt,
  })  : lastUsed = lastUsed ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vendorName': vendorName,
      'normalizedName': normalizedName,
      'category': category,
      'usageCount': usageCount,
      'lastUsed': lastUsed.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory VendorMapping.fromMap(Map<String, dynamic> map) {
    return VendorMapping(
      id: map['id'] as int?,
      vendorName: map['vendorName'] as String,
      normalizedName: map['normalizedName'] as String,
      category: map['category'] as String,
      usageCount: map['usageCount'] as int? ?? 1,
      lastUsed: DateTime.parse(map['lastUsed'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  VendorMapping copyWith({
    int? id,
    String? vendorName,
    String? normalizedName,
    String? category,
    int? usageCount,
    DateTime? lastUsed,
    DateTime? createdAt,
  }) {
    return VendorMapping(
      id: id ?? this.id,
      vendorName: vendorName ?? this.vendorName,
      normalizedName: normalizedName ?? this.normalizedName,
      category: category ?? this.category,
      usageCount: usageCount ?? this.usageCount,
      lastUsed: lastUsed ?? this.lastUsed,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
