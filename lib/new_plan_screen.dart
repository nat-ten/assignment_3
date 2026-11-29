import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'database_helper.dart';
import 'food_item.dart';
import 'food_plan.dart';

class NewPlanScreen extends StatefulWidget {
  final Map<String, dynamic>? existingPlan;

  const NewPlanScreen({
    super.key,
    this.existingPlan,
  });

  @override
  State<NewPlanScreen> createState() => _NewPlanScreenState();
}

class _NewPlanScreenState extends State<NewPlanScreen> {
  final db = DatabaseHelper.instance;

  final budgetController = TextEditingController();

  List<FoodItem> foods = [];
  Map<int, int> quantities = {};

  DateTime selectedDate = DateTime.now();

  double totalCost = 0;
  bool loading = true;

  bool get isEditing => widget.existingPlan != null;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final allFoods = await db.getFoodItems();

    if (!mounted) return;

    setState(() {
      foods = allFoods;

      if (isEditing) {
        final plan = widget.existingPlan!;

        selectedDate = DateTime.parse(plan['date']);

        budgetController.text =
            plan['budget'].toString();

        final savedItems =
        (plan['items'] as List).map((item) {
          return FoodItem.fromMap({
            'id': item['id'],
            'name': item['name'],
            'cost': item['cost'],
          });
        }).toList();

        quantities.clear();

        for (final item in savedItems) {
          quantities[item.id!] =
              (quantities[item.id!] ?? 0) + 1;
        }

        calculateTotal();
      }

      loading = false;
    });
  }

  void calculateTotal() {
    totalCost = 0;

    quantities.forEach((foodId, quantity) {
      final food = foods.firstWhere(
            (item) => item.id == foodId,
      );

      totalCost += food.cost * quantity;
    });
  }

  void increaseQuantity(FoodItem food) {
    setState(() {
      quantities[food.id!] =
          (quantities[food.id!] ?? 0) + 1;

      calculateTotal();
    });
  }

  void decreaseQuantity(FoodItem food) {
    setState(() {
      final current = quantities[food.id!] ?? 0;

      if (current <= 1) {
        quantities.remove(food.id);
      } else {
        quantities[food.id!] = current - 1;
      }

      calculateTotal();
    });
  }

  int get totalQuantity {
    return quantities.values.fold(
      0,
          (sum, quantity) => sum + quantity,
    );
  }

  double get budget =>
      double.tryParse(budgetController.text) ?? 0;

  bool get exceedsBudget => totalCost > budget;

  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  Future<void> savePlan() async {
    final enteredBudget = budget;

    if (enteredBudget <= 0) {
      showMessage('Please enter a valid budget.');
      return;
    }

    if (totalQuantity == 0) {
      showMessage('Please select at least one food item.');
      return;
    }

    calculateTotal();

    if (totalCost > enteredBudget) {
      showMessage('Your total exceeds your daily budget!');
      return;
    }

    final selectedItems = <FoodItem>[];

    quantities.forEach((foodId, quantity) {
      final food = foods.firstWhere(
            (item) => item.id == foodId,
      );

      for (int i = 0; i < quantity; i++) {
        selectedItems.add(food);
      }
    });

    final plan = FoodPlan(
      id: isEditing
          ? widget.existingPlan!['id'] as int
          : null,
      items: selectedItems,
      date: selectedDate,
      budget: enteredBudget,
      cost: totalCost,
    );

    try {
      if (isEditing) {
        await db.updateFoodPlan(plan);
      } else {
        await db.insertFoodPlan(plan);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Food plan updated successfully!'
                : 'Food plan saved successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      showMessage(
        'Could not save plan. Check your selected foods.',
      );
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> showFoodDialog({FoodItem? food}) async {
    final nameController = TextEditingController(
      text: food?.name ?? '',
    );

    final costController = TextEditingController(
      text: food?.cost.toString() ?? '',
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            food == null ? 'Add New Food' : 'Edit Food',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Food Name',
                  prefixIcon: Icon(Icons.restaurant),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: costController,
                keyboardType:
                const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Cost',
                  prefixIcon: Icon(Icons.attach_money),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final cost = double.tryParse(
                  costController.text.trim(),
                );

                if (name.isEmpty || cost == null || cost <= 0) {
                  return;
                }

                if (food == null) {
                  await db.insertFoodItem(
                    FoodItem(name: name, cost: cost),
                  );
                } else {
                  await db.updateFoodItem(
                    FoodItem(
                      id: food.id,
                      name: name,
                      cost: cost,
                    ),
                  );
                }

                if (!context.mounted) return;
                Navigator.pop(context, true);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    costController.dispose();

    if (result == true) {
      await loadData();
      if (mounted) {
        showMessage('Food item saved.');
      }
    }
  }

  Future<void> deleteFood(FoodItem food) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Food'),
        content: Text(
          'Are you sure you want to delete ${food.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await db.deleteFoodItem(food.id!);

      setState(() {
        foods.removeWhere((item) => item.id == food.id);
        quantities.remove(food.id);
        calculateTotal();
      });

      showMessage('Food item deleted.');
    } catch (e) {
      showMessage(
        'Cannot delete this food because it is used in a saved plan.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Food Plan' : 'Create Food Plan',
        ),
        backgroundColor: const Color(0xFFB83227),
        foregroundColor: Colors.white,
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Your Plan',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                TextField(
                  controller: budgetController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Budget',
                    prefixIcon: Icon(Icons.attach_money),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 15),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.calendar_month,
                    color: Color(0xFFB83227),
                  ),
                  title: const Text('Date'),
                  subtitle: Text(
                    DateFormat.yMMMMd().format(selectedDate),
                  ),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: pickDate,
                ),

                const Divider(height: 30),

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Italian Menu',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showFoodDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Food'),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                if (foods.isEmpty)
                  const Text('No food items available.'),

                ...foods.map((food) {
                  final quantity = quantities[food.id] ?? 0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                        food.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      subtitle: Text(
                        '\$${food.cost.toStringAsFixed(2)} each',
                      ),

                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: Color(0xFFB83227),
                            ),
                            onPressed: quantity > 0
                                ? () => decreaseQuantity(food)
                                : null,
                          ),

                          SizedBox(
                            width: 25,
                            child: Text(
                              '$quantity',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          IconButton(
                            icon: const Icon(
                              Icons.add_circle_outline,
                              color: Color(0xFF6B8E23),
                            ),
                            onPressed: () => increaseQuantity(food),
                          ),

                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                showFoodDialog(food: food);
                              } else {
                                deleteFood(food);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 20),

                Card(
                  color: const Color(0xFFFFF1E6),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          'Selected Items: $totalQuantity',
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Total: \$${totalCost.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Budget: \$${budget.toStringAsFixed(2)}',
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Remaining: \$${(budget - totalCost).toStringAsFixed(2)}',
                          style: TextStyle(
                            color: exceedsBudget
                                ? Colors.red
                                : Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        if (exceedsBudget)
                          const Text(
                            'Budget exceeded!',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: exceedsBudget ? null : savePlan,
                icon: const Icon(Icons.save),
                label: Text(
                  isEditing ? 'Update Plan' : 'Save Food Plan',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB83227),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
