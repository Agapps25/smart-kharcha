// lib/utils/category_utils.dart - simplified version
import 'package:flutter/material.dart';
import '../models/transaction.dart' as trans_model;

class CategoryUtils {
  static Color getColor(trans_model.Category category) {
    switch (category) {
      case trans_model.Category.food:
        return Colors.orange.shade600;
      case trans_model.Category.transport:
        return Colors.blue.shade600;
      case trans_model.Category.shopping:
        return Colors.purple.shade600;
      case trans_model.Category.bills:
        return Colors.red.shade600;
      case trans_model.Category.entertainment:
        return Colors.pink.shade600;
      case trans_model.Category.health:
        return Colors.teal.shade600;
      case trans_model.Category.education:
        return Colors.indigo.shade600;
      case trans_model.Category.salary:
        return Colors.green.shade600;
      case trans_model.Category.investment:
        return Colors.lightGreen.shade600;
      case trans_model.Category.gift:
        return Colors.amber.shade600;
      case trans_model.Category.other:
      
        return Colors.grey.shade600;
    }
  }

  static IconData getIcon(trans_model.Category category) {
    switch (category) {
      case trans_model.Category.food:
        return Icons.restaurant;
      case trans_model.Category.transport:
        return Icons.directions_car;
      case trans_model.Category.shopping:
        return Icons.shopping_bag;
      case trans_model.Category.bills:
        return Icons.receipt_long;
      case trans_model.Category.entertainment:
        return Icons.movie;
      case trans_model.Category.health:
        return Icons.medical_services;
      case trans_model.Category.education:
        return Icons.school;
      case trans_model.Category.salary:
        return Icons.payments;
      case trans_model.Category.investment:
        return Icons.trending_up;
      case trans_model.Category.gift:
        return Icons.card_giftcard;
      case trans_model.Category.other:
      
        return Icons.category;
    }
  }
}