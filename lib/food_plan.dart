import 'food_item.dart';

class FoodPlan {
  List<FoodItem> items = [];
  DateTime? date;
  double budget = 0.0;
  double cost = 0.0;

   FoodPlan({
     required this.items,
     required this.date,
     required this.budget,
     required this.cost
  });
}

String formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}