import 'package:flutter/material.dart';
import 'package:nutrition_calender/components/data_dummy.dart';
import 'package:nutrition_calender/constants/dbhelper.dart';

class SelectItems extends StatefulWidget {
  final String date;
  final int time; // 0 = breakfast, 1 = lunch, 2 = dinner, 3 = other
  final VoidCallback onUpdate;

  const SelectItems({
    super.key,
    required this.date,
    required this.time,
    required this.onUpdate,
  });

  @override
  State<SelectItems> createState() => _SelectItemsState();
}

class _SelectItemsState extends State<SelectItems> {
  List<Item> items = [];
  List<TextEditingController> controllers = [];
  bool loading = true; // track async loading

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    // Ensure the date exists in check map
    final et = check.putIfAbsent(widget.date, () => EatingTime());

    // Get the correct meal list based on time
    switch (widget.time) {
      case 0:
        items = et.breakfast;
        break;
      case 1:
        items = et.lunch;
        break;
      case 2:
        items = et.dinner;
        break;
      case 3:
        items = et.other;
        break;
    }

    // If empty, fetch all items from DB
    if (items.isEmpty) {
      final rows = await DatabaseHelper().getAllItems();

      items = rows.map((row) {
        // Prefer English name, fallback to Bengali, fallback to 'Unknown'
        String name = row['Food name in English']?.toString().trim() ?? '';
        if (name.isEmpty) {
          name = row['Food name in Bengali']?.toString().trim() ?? 'Unknown';
        }
        return Item(name, false);
      }).toList();

      // Add them to the current EatingTime list so they persist
      switch (widget.time) {
        case 0:
          et.breakfast = items;
          break;
        case 1:
          et.lunch = items;
          break;
        case 2:
          et.dinner = items;
          break;
        case 3:
          et.other = items;
          break;
      }
    }

    // Initialize controllers for all items
    controllers = items.map((item) => TextEditingController(text: item.amount.toString())).toList();

    setState(() {
      loading = false; // finished loading
    });
  }

  @override
  void dispose() {
    for (var c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return items.isEmpty
        ? Center(
            child: Text(
              "No items added for this meal.",
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final controller = controllers[index];

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  leading: Checkbox(
                    value: item.state,
                    onChanged: (val) {
                      setState(() {
                        item.state = val ?? false;
                      });
                      widget.onUpdate();
                    },
                  ),
                  title: Text(item.name),
                  trailing: SizedBox(
                    width: 80,
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        suffixText: 'g',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      ),
                      onChanged: (val) {
                        double? amount = double.tryParse(val);
                        if (amount != null && amount > 0) {
                          setState(() {
                            item.amount = amount;
                          });
                          widget.onUpdate();
                        }
                      },
                    ),
                  ),
                ),
              );
            },
          );
  }
}
