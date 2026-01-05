import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'transaction.g.dart';

@HiveType(typeId: 0)
enum TransactionType { 
  @HiveField(0) income, 
  @HiveField(1) expense 
}

@HiveType(typeId: 1)
enum Category {
  @HiveField(0) food, @HiveField(1) transport, @HiveField(2) shopping,
  @HiveField(3) entertainment, @HiveField(4) bills, @HiveField(5) health,
  @HiveField(6) education, @HiveField(7) salary, @HiveField(8) investment,
  @HiveField(9) gift, @HiveField(10) other
}

@HiveType(typeId: 2)
enum PaymentMethod { 
  @HiveField(0) cash, @HiveField(1) upi, @HiveField(2) card, 
  @HiveField(3) netBanking, @HiveField(4) wallet, @HiveField(5) other 
}

@HiveType(typeId: 3)
class TransactionModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final double amount;
  @HiveField(3)
  final DateTime date;
  @HiveField(4)
  final Category category;
  @HiveField(5)
  final PaymentMethod paymentMethod;
  @HiveField(6)
  final TransactionType type;
  @HiveField(7)
  final String? description;
  @HiveField(8)  // ✅ NEW FIELD
  final DateTime createdAt;
  @HiveField(9)  // ✅ NEW FIELD
  DateTime updatedAt;

  TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    required this.paymentMethod,
    required this.type,
    this.description,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : 
    createdAt = createdAt ?? date,
    updatedAt = updatedAt ?? date {
    // ✅ MODEL LEVEL VALIDATION
    _validate();
  }

  void _validate() {
    assert(id.isNotEmpty, 'Transaction ID cannot be empty');
    assert(title.isNotEmpty, 'Title cannot be empty');
    assert(amount > 0, 'Amount must be positive');
    assert(date.isBefore(DateTime.now().add(const Duration(days: 1))), 
        'Date cannot be in future');
    assert(date.isAfter(DateTime(2020, 1, 1).subtract(const Duration(days: 1))), 
        'Date must be after 2020');
  }

  // ✅ FACTORY CONSTRUCTOR WITH VALIDATION
  factory TransactionModel.create({
    required String title,
    required double amount,
    required Category category,
    required PaymentMethod paymentMethod,
    required TransactionType type,
    String? description,
    DateTime? date,
  }) {
    // Input sanitization
    final sanitizedTitle = _sanitizeInput(title);
    final sanitizedDesc = description != null ? _sanitizeInput(description) : null;
    
    if (sanitizedTitle.isEmpty) {
      throw ArgumentError('Title cannot be empty after sanitization');
    }
    
    if (amount <= 0 || amount > 1000000000) {
      throw ArgumentError('Amount must be between ₹1 and ₹1,00,00,00,000');
    }
    
    final now = DateTime.now();
    return TransactionModel(
      id: '${now.microsecondsSinceEpoch}_${DateTime.now().millisecondsSinceEpoch}',
      title: sanitizedTitle,
      amount: amount,
      date: date ?? now,
      category: category,
      paymentMethod: paymentMethod,
      type: type,
      description: sanitizedDesc,
      createdAt: now,
      updatedAt: now,
    );
  }

  // ✅ COPY WITH METHOD (for updates)
  TransactionModel copyWith({
    String? id,
    String? title,
    double? amount,
    DateTime? date,
    Category? category,
    PaymentMethod? paymentMethod,
    TransactionType? type,
    String? description,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      type: type ?? this.type,
      description: description ?? this.description,
      createdAt: this.createdAt,
      updatedAt: DateTime.now(), // Update timestamp
    );
  }

  static String _sanitizeInput(String input) {
    return input
        .trim()
        .replaceAll(RegExp(r'[<>{}[\]]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  // ✅ UI Helpers for Icons
  IconData get categoryIcon {
    switch (category) {
      case Category.food: return Icons.restaurant;
      case Category.transport: return Icons.directions_car;
      case Category.shopping: return Icons.shopping_bag;
      case Category.bills: return Icons.receipt_long;
      case Category.salary: return Icons.payments;
      case Category.health: return Icons.medical_services;
      case Category.entertainment: return Icons.movie;
      case Category.education: return Icons.school;
      case Category.investment: return Icons.trending_up;
      case Category.gift: return Icons.card_giftcard;
      case Category.other: return Icons.category;
    }
  }

  // ✅ COLOR BASED ON TYPE
  Color get typeColor => type == TransactionType.income ? 
      const Color(0xFF00B894) : const Color(0xFFD63031);

  // ✅ CATEGORY NAME HELPER
  String get categoryName {
    switch (category) {
      case Category.food: return 'Food';
      case Category.transport: return 'Transport';
      case Category.shopping: return 'Shopping';
      case Category.bills: return 'Bills';
      case Category.salary: return 'Salary';
      case Category.health: return 'Health';
      case Category.entertainment: return 'Entertainment';
      case Category.education: return 'Education';
      case Category.investment: return 'Investment';
      case Category.gift: return 'Gift';
      case Category.other: return 'Other';
    }
  }

  // ✅ PAYMENT METHOD NAME HELPER
  String get paymentMethodName {
    switch (paymentMethod) {
      case PaymentMethod.cash: return 'Cash';
      case PaymentMethod.upi: return 'UPI';
      case PaymentMethod.card: return 'Card';
      case PaymentMethod.netBanking: return 'Net Banking';
      case PaymentMethod.wallet: return 'Wallet';
      case PaymentMethod.other: return 'Other';
    }
  }

  // ✅ TRANSACTION TYPE NAME HELPER
  String get typeName {
    switch (type) {
      case TransactionType.income: return 'Income';
      case TransactionType.expense: return 'Expense';
    }
  }

  // ✅ EXPENSE CATEGORIES
  static List<Category> get expenseCategories => [
    Category.food,
    Category.transport,
    Category.shopping,
    Category.entertainment,
    Category.bills,
    Category.health,
    Category.education,
    Category.other,
  ];

  // ✅ INCOME CATEGORIES
  static List<Category> get incomeCategories => [
    Category.salary,
    Category.investment,
    Category.gift,
    Category.other,
  ];

  // ✅ TO MAP FOR EXPORT
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date.toIso8601String(),
      'category': category.name,
      'paymentMethod': paymentMethod.name,
      'type': type.name,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  // ✅ FROM MAP
  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date']),
      category: Category.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => Category.other,
      ),
      paymentMethod: PaymentMethod.values.firstWhere(
        (p) => p.name == map['paymentMethod'],
        orElse: () => PaymentMethod.other,
      ),
      type: TransactionType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => TransactionType.expense,
      ),
      description: map['description'],
      createdAt: DateTime.parse(map['createdAt'] ?? map['date']),
      updatedAt: DateTime.parse(map['updatedAt'] ?? map['date']),
    );
  }

  // ✅ EQUALS AND HASHCODE FOR PERFORMANCE
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          date == other.date;

  @override
  int get hashCode => id.hashCode ^ date.hashCode;
}