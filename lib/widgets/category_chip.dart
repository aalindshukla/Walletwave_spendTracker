import 'package:flutter/material.dart';

class AppCategories {
  static const List<String> all = [
    'Food & Dining',
    'Shopping',
    'Transport',
    'Bills & Utilities',
    'Entertainment',
    'Healthcare',
    'Education',
    'Travel',
    'Groceries',
    'Personal Care',
    'Investments',
    'Others',
  ];

  static Color getColor(String category) {
    final colors = {
      'Food & Dining': const Color(0xFFFF6B6B),
      'Shopping': const Color(0xFFA855F7),
      'Transport': const Color(0xFF3B82F6),
      'Bills & Utilities': const Color(0xFFEF4444),
      'Entertainment': const Color(0xFFEC4899),
      'Healthcare': const Color(0xFF10B981),
      'Education': const Color(0xFF6366F1),
      'Travel': const Color(0xFF14B8A6),
      'Groceries': const Color(0xFFF59E0B),
      'Personal Care': const Color(0xFF06B6D4),
      'Investments': const Color(0xFF8B5CF6),
      'Others': const Color(0xFF6B7280),
    };
    return colors[category] ?? const Color(0xFF6B7280);
  }

  static IconData getIcon(String category) {
    final icons = {
      'Food & Dining': Icons.restaurant_rounded,
      'Shopping': Icons.shopping_bag_rounded,
      'Transport': Icons.directions_car_rounded,
      'Bills & Utilities': Icons.receipt_long_rounded,
      'Entertainment': Icons.movie_rounded,
      'Healthcare': Icons.local_hospital_rounded,
      'Education': Icons.school_rounded,
      'Travel': Icons.flight_rounded,
      'Groceries': Icons.shopping_cart_rounded,
      'Personal Care': Icons.spa_rounded,
      'Investments': Icons.trending_up_rounded,
      'Others': Icons.category_rounded,
    };
    return icons[category] ?? Icons.category_rounded;
  }
}

class CategoryChip extends StatelessWidget {
  final String category;
  final bool isSelected;
  final VoidCallback? onTap;
  final bool compact;

  const CategoryChip({
    super.key,
    required this.category,
    this.isSelected = false,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppCategories.getColor(category);
    final icon = AppCategories.getIcon(category);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 6 : 10,
        ),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.25) : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(compact ? 10 : 14),
          border: Border.all(
            color: isSelected ? color.withOpacity(0.6) : color.withOpacity(0.15),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: compact ? 14 : 18,
              color: isSelected ? color : color.withOpacity(0.7),
            ),
            SizedBox(width: compact ? 4 : 8),
            Text(
              category,
              style: TextStyle(
                color: isSelected ? color : Colors.white.withOpacity(0.8),
                fontSize: compact ? 11 : 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
