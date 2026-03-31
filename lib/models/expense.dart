class Expense {
  final int? id;
  final double amount;
  final String category;
  final DateTime date;
  final String? description;
  final String? bankMessage;
  final String? vendor;

  Expense({
    this.id,
    required this.amount,
    required this.category,
    required this.date,
    this.description,
    this.bankMessage,
    this.vendor,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'description': description,
      'bankMessage': bankMessage,
      'vendor': vendor,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String),
      description: map['description'] as String?,
      bankMessage: map['bankMessage'] as String?,
      vendor: map['vendor'] as String?,
    );
  }

  Expense copyWith({
    int? id,
    double? amount,
    String? category,
    DateTime? date,
    String? description,
    String? bankMessage,
    String? vendor,
  }) {
    return Expense(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      description: description ?? this.description,
      bankMessage: bankMessage ?? this.bankMessage,
      vendor: vendor ?? this.vendor,
    );
  }
}
