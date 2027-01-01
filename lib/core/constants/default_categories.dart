import 'package:flutter/material.dart';

enum CategoryType {
  productive,
  neutral,
  wasted;

  String get label {
    switch (this) {
      case CategoryType.productive:
        return 'Productive';
      case CategoryType.neutral:
        return 'Neutral';
      case CategoryType.wasted:
        return 'Wasted';
    }
  }
}

class DefaultCategorySeed {
  final String name;
  final int colorValue;
  final int iconCodePoint;
  final CategoryType type;
  final int dailyGoalHours;

  const DefaultCategorySeed({
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
    required this.type,
    this.dailyGoalHours = 0,
  });
}

const List<DefaultCategorySeed> defaultCategories = [
  DefaultCategorySeed(
    name: 'Study',
    colorValue: 0xFF2563EB,
    iconCodePoint: 0xe3dd, // Icons.menu_book
    type: CategoryType.productive,
    dailyGoalHours: 4,
  ),
  DefaultCategorySeed(
    name: 'Work',
    colorValue: 0xFF059669,
    iconCodePoint: 0xe6f0, // Icons.work
    type: CategoryType.productive,
    dailyGoalHours: 6,
  ),
  DefaultCategorySeed(
    name: 'Exercise',
    colorValue: 0xFFEA580C,
    iconCodePoint: 0xe28d, // Icons.fitness_center
    type: CategoryType.productive,
    dailyGoalHours: 1,
  ),
  DefaultCategorySeed(
    name: 'Sleep',
    colorValue: 0xFF6366F1,
    iconCodePoint: 0xe0bd, // Icons.bedtime
    type: CategoryType.neutral,
    dailyGoalHours: 8,
  ),
  DefaultCategorySeed(
    name: 'Entertainment',
    colorValue: 0xFFDC2626,
    iconCodePoint: 0xe638, // Icons.tv
    type: CategoryType.wasted,
    dailyGoalHours: 0,
  ),
  DefaultCategorySeed(
    name: 'Social',
    colorValue: 0xFFD97706,
    iconCodePoint: 0xe491, // Icons.people
    type: CategoryType.neutral,
    dailyGoalHours: 0,
  ),
  DefaultCategorySeed(
    name: 'Other',
    colorValue: 0xFF6B7280,
    iconCodePoint: 0xe148, // Icons.category
    type: CategoryType.neutral,
    dailyGoalHours: 0,
  ),
];

const List<IconData> availableCategoryIcons = [
  Icons.menu_book,
  Icons.work,
  Icons.fitness_center,
  Icons.bedtime,
  Icons.tv,
  Icons.people,
  Icons.category,
  Icons.code,
  Icons.restaurant,
  Icons.directions_car,
  Icons.music_note,
  Icons.shopping_bag,
  Icons.brush,
  Icons.sports_esports,
];

const List<Color> availableCategoryColors = [
  Color(0xFF2563EB),
  Color(0xFF059669),
  Color(0xFFEA580C),
  Color(0xFF6366F1),
  Color(0xFFDC2626),
  Color(0xFFD97706),
  Color(0xFF6B7280),
  Color(0xFF9333EA),
  Color(0xFF0891B2),
  Color(0xFFDB2777),
];
