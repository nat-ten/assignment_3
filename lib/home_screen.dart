import 'package:material_ui/material_ui.dart';
import 'new_plan_screen.dart';
import 'food_item.dart';
import 'food_plan.dart';
import 'database_helper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _foodPlans = [];
  final db = DatabaseHelper.instance;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    debugPrint('Home initState');
    _loadFoodPlans();
  }

  //Load food plans from SQLite
  Future<void> _loadFoodPlans() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final plans =
      await DatabaseHelper.instance.getAllFoodPlans();
      if (!mounted) return;

      setState(() {
        _foodPlans = plans;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading food plans: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  //Open new food plan screen
  Future<void> _openNewFoodPlan() async {
    final result = await Navigator.push<FoodPlan>(
      context,
      MaterialPageRoute(
        builder: (context) => const NewPlanScreen(),
      ),
    );

    debugPrint('result: ${result?.items.length}');

    if (result != null) {
      await _loadFoodPlans();
    }
  }

  //Confirm and delete food plan
  Future<void> _confirmDelete(int index) async {
    final plan = _foodPlans[index];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete food plan?'),
        content: Text(
          'Food plan for ${plan['date']} will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    debugPrint('confirmed: $confirmed');

    if (confirmed == true) {
      try {
        await DatabaseHelper.instance.deleteFoodPlan(
          plan['id'] as int,
        );

        await _loadFoodPlans();
      } catch (e) {
        debugPrint('Error deleting food plan: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Plans'),
      ),

      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : _foodPlans.isEmpty
          ? _buildEmpty()
          : _buildList(),

      floatingActionButton: FloatingActionButton(
        onPressed: _openNewFoodPlan,
        child: const Icon(Icons.add),
      ),
    );
  }

  //Empty state
  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),

          const Text(
            'No food plans yet',
            style: TextStyle(fontSize: 18),
          ),
        ],
      ),
    );
  }

  //Food plan list
  Widget _buildList() {
    return RefreshIndicator(
      onRefresh: _loadFoodPlans,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _foodPlans.length,
        itemBuilder: (context, index) {
          final plan = _foodPlans[index];

          final items =
          plan['items'] as List<dynamic>;

          return GestureDetector(
            onLongPress: () => _confirmDelete(index),

            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    //Food plan date
                    Text(
                      'Food Plan - ${plan['date']}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    //Budget
                    Text(
                      'Budget: \$${(plan['budget'] as num).toStringAsFixed(2)}',
                    ),

                    //Total cost
                    Text(
                      'Total Cost: \$${(plan['cost'] as num).toStringAsFixed(2)}',
                    ),

                    const Divider(),

                    //Food items
                    const Text(
                      'Food Items:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    ...items.map((item) {
                      final quantity =
                      item['quantity'] as int;

                      final price =
                      (item['cost'] as num).toDouble();

                      final total = price * quantity;

                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: 6,
                        ),

                        child: Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,

                          children: [
                            Expanded(
                              child: Text(
                                '${item['name']} x$quantity',
                              ),
                            ),

                            Text(
                              '\$${total.toStringAsFixed(2)}',
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

