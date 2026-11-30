import 'package:material_ui/material_ui.dart';
import 'food_item.dart';

class FoodDialog extends StatefulWidget {
  final FoodItem? food;

  final Future<void> Function(
      String name,
      double cost,
      ) onSave;

  const FoodDialog({
    super.key,
    this.food,
    required this.onSave,
  });

  @override
  State<FoodDialog> createState() => _FoodDialogState();
}

class _FoodDialogState extends State<FoodDialog> {
  late final TextEditingController nameController;
  late final TextEditingController costController;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.food?.name ?? '',
    );

    costController = TextEditingController(
      text: widget.food?.cost.toString() ?? '',
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    costController.dispose();

    super.dispose();
  }

  Future<void> save() async {
    final name = nameController.text.trim();

    final cost = double.tryParse(
      costController.text.trim(),
    );

    if (name.isEmpty || cost == null || cost <= 0) {
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      await widget.onSave(name, cost);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save food item: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.food == null ? 'Add New Food' : 'Edit Food',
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
          onPressed: saving
              ? null
              : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),

        ElevatedButton(
          onPressed: saving ? null : save,
          child: saving
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          )
              : const Text('Save'),
        ),
      ],
    );
  }
}
