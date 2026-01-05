import 'package:flutter/material.dart';
import '../models/transaction.dart';

class CategoryChips extends StatelessWidget {
  final TransactionType transactionType;
  final Category? selectedCategory;
  final ValueChanged<Category> onSelected;
  final String Function(Category)? getCategoryDisplayName;

  const CategoryChips({
    super.key,
    required this.transactionType,
    required this.selectedCategory,
    required this.onSelected,
    this.getCategoryDisplayName,
  });

  List<Category> get _categories {
    return transactionType == TransactionType.income
        ? TransactionModel.incomeCategories
        : TransactionModel.expenseCategories;
  }

  String _categoryLabel(Category category) {
    // ✅ Use custom display name if provided
    if (getCategoryDisplayName != null) {
      return getCategoryDisplayName!(category);
    }
    
    // Default: capitalize first letter or use custom names
    switch (category) {
      case Category.food: return 'Food';
      case Category.transport: return 'Transport';
      case Category.shopping: return 'Shopping';
      case Category.entertainment: return 'Entertainment';
      case Category.bills: return 'Bills';
      case Category.health: return 'Health';
      case Category.education: return 'Education';
      case Category.salary: return 'Salary';
      case Category.investment: return 'Investment';
      case Category.gift: return 'Gift';
      case Category.other: return 'Other';
    }
  }

  IconData _categoryIcon(Category category) {
    switch (category) {
      case Category.food:
        return Icons.restaurant;
      case Category.transport:
        return Icons.directions_car;
      case Category.shopping:
        return Icons.shopping_bag;
      case Category.entertainment:
        return Icons.movie;
      case Category.bills:
        return Icons.receipt_long;
      case Category.health:
        return Icons.medical_services;
      case Category.education:
        return Icons.school;
      case Category.salary:
        return Icons.payments;
      case Category.investment:
        return Icons.trending_up;
      case Category.gift:
        return Icons.card_giftcard;
      case Category.other:
        return Icons.category;
    }
  }

  Color _categoryColor(Category category, bool isSelected, ThemeData theme) {
    if (isSelected) {
      return transactionType == TransactionType.income
          ? Colors.green
          : Colors.red;
    }
    return theme.brightness == Brightness.dark
        ? Colors.grey.shade700
        : Colors.grey.shade200;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _categories.map((category) {
        final isSelected = category == selectedCategory;
        final label = _categoryLabel(category);
        final icon = _categoryIcon(category);
        final color = _categoryColor(category, isSelected, theme);

        return ChoiceChip(
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected 
                    ? Colors.white 
                    : (isDarkMode ? Colors.white70 : Colors.grey.shade700),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
          selected: isSelected,
          selectedColor: transactionType == TransactionType.income
              ? Colors.green
              : Colors.red,
          backgroundColor: color,
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : 
                (isDarkMode ? Colors.white70 : Colors.black),
          ),
          onSelected: (_) => onSelected(category),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: isSelected 
                  ? Colors.transparent 
                  : (isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400),
              width: 1,
            ),
          ),
          // ✅ ACCESSIBILITY
          tooltip: label,
          // semanticLabel: '$label category for ${transactionType == TransactionType.income ? 'income' : 'expense'}',
        );
      }).toList(),
    );
  }
}