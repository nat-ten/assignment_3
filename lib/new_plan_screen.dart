import 'package:material_ui/material_ui.dart';
import 'food_item.dart';
import 'food_plan.dart';
import 'database_helper.dart';

class NewPlanScreen extends StatefulWidget {
  const NewPlanScreen({super.key});

  @override
  State<NewPlanScreen> createState() => _NewPlanScreenState();
}

class _NewPlanScreenState extends State<NewPlanScreen> {
  double _budget = 0.0;
  double _cost = 0.0;
  List<FoodItem> _items = [];
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    debugPrint('NewPlan initState');
  }

  @override
  void dispose() {
    debugPrint('NewPlan dispose');
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    debugPrint('picked: $picked');
    if (picked != null) {
      setState(() {
        _date = picked;
      });
    }
  }

  void addItem() {

  }

  void _done() {
    final plan = FoodPlan(
      items: _items,
      date: _date,
      budget: _budget,
      cost: _cost
    );
    //add plan to database here
    Navigator.pop(context, plan);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Task')),
      body: _items.isEmpty ? _buildEmpty() : _buildList(),
      floatingActionButton: FloatingActionButton(
        onPressed: _openNewPlan,
        child: const Icon(Icons.add),
      ),
    );
  }
}