import 'food_item.dart';

class FoodPlan {
  final int? id;
  final List<FoodItem> items;
  final DateTime? date;
  final double budget;
  final double cost;

  FoodPlan({
    this.id,
    required this.items,
    required this.date,
    required this.budget,
    required this.cost,
  });
}

String formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '${date.year}-$month-$day';
}