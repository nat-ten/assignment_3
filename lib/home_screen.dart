import 'package:material_ui/material_ui.dart';
import 'new_plan_screen.dart';
import 'food_item.dart';
import 'food_plan.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<FoodPlan> _plans = [];

  @override
  void initState() {
    super.initState();
    debugPrint('Home initState');
  }

  Future<void> _openNewTask() async {
    final result = await Navigator.push<FoodPlan>(
      context,
      MaterialPageRoute(builder: (context) => const NewPlanScreen()),
    );
    if (result != null) {
      setState(() {
        _plans.add(result);
      });
    }
  }

  Future<void> _confirmDelete(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete plan?'),
        content: Text('Plan for ${_plans[index].date} will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    debugPrint('confirmed: $confirmed');
    if (confirmed == true) {
      setState(() {
        _plans.removeAt(index);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Task')),
      floatingActionButton: FloatingActionButton(
        onPressed: _openNewTask,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/logo.png', width: 140),
          const SizedBox(height: 16),
          const Text('No plans yet', style: TextStyle(fontSize: 18)),
        ],
      ),
    );
  }


}