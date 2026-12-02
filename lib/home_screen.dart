import 'package:material_ui/material_ui.dart';
import 'database_helper.dart';
import 'new_plan_screen.dart';
import 'food_plan.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _foodPlans = [];

  bool _isLoading = true;

  //Search state
  DateTime? _selectedDate;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    debugPrint('Home initState');

    _loadFoodPlans();
  }

  //Load all food plans
  Future<void> _loadFoodPlans() async {
    setState(() {
      _isLoading = true;
      _isSearching = false;
      _selectedDate = null;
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

  //Search food plans by date
  Future<void> _searchByDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null) return;

    setState(() {
      _isLoading = true;
      _selectedDate = pickedDate;
      _isSearching = true;
    });

    try {
      final result =
      await DatabaseHelper.instance.getFoodPlanByDate(
        pickedDate,
      );

      if (!mounted) return;

      setState(() {
        _foodPlans = result == null ? [] : [result];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error searching food plans: $e');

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
      if (_isSearching && _selectedDate != null) {
        await _searchSelectedDate();
      } else {
        await _loadFoodPlans();
      }
    }
  }

  //Refresh current date search
  Future<void> _searchSelectedDate() async {
    if (_selectedDate == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final result =
      await DatabaseHelper.instance.getFoodPlanByDate(
        _selectedDate!,
      );

      if (!mounted) return;

      setState(() {
        _foodPlans = result == null ? [] : [result];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error refreshing search: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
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

    if (confirmed == true) {
      try {
        await DatabaseHelper.instance.deleteFoodPlan(
          plan['id'] as int,
        );

        if (_isSearching) {
          await _searchSelectedDate();
        } else {
          await _loadFoodPlans();
        }
      } catch (e) {
        debugPrint('Error deleting food plan: $e');
      }
    }
  }

  Future<void> _openEditPlan(Map<String, dynamic> plan) async {
    final result = await Navigator.push<FoodPlan>(
      context,
      MaterialPageRoute(
        builder: (context) => NewPlanScreen(
          existingPlan: plan,
        ),
      ),
    );

    if (result != null) {
      if (_isSearching && _selectedDate != null) {
        await _searchSelectedDate();
      } else {
        await _loadFoodPlans();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Plans'),
        backgroundColor: const Color(0xFFB83227),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search by date',
            onPressed: _searchByDate,
          ),
        ],
      ),

      body: Column(
        children: [
          //Search information
          if (_isSearching)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Results for ${formatDate(_selectedDate!)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  TextButton(
                    onPressed: _loadFoodPlans,
                    child: const Text('Clear Search'),
                  ),
                ],
              ),
            ),

          //Main content
          Expanded(
            child: _isLoading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : _foodPlans.isEmpty
                ? _isSearching
                ? _buildNoResults()
                : _buildEmpty()
                : _buildList(),
          ),
        ],
      ),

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
          Image.asset(
            'assets/knife_and_fork.png',
            width: 140,
          ),
          const SizedBox(height: 16),
          const Text(
            'No food plans yet',
            style: TextStyle(fontSize: 18),
          ),
        ],
      ),
    );
  }

  //No search results
  Widget _buildNoResults() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'No food plans found',
            style: TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'No plans exist for ${formatDate(_selectedDate!)}',
          ),
        ],
      ),
    );
  }

  //Food plan list
  Widget _buildList() {
    return RefreshIndicator(
      onRefresh: _isSearching
          ? _searchSelectedDate
          : _loadFoodPlans,

      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _foodPlans.length,

        itemBuilder: (context, index) {
          final plan = _foodPlans[index];

          final items =
          plan['items'] as List<dynamic>;

          return GestureDetector(
            onTap: () => _openEditPlan(plan),
            onLongPress: () => _confirmDelete(index),

            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Food Plan - ${plan['date']}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Budget: \$${(plan['budget'] as num).toStringAsFixed(2)}',
                    ),

                    Text(
                      'Total Cost: \$${(plan['cost'] as num).toStringAsFixed(2)}',
                    ),

                    const Divider(),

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
