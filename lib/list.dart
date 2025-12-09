import 'package:flutter/material.dart';

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({super.key});

  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  // القايمة الأساسية
  final Map<String, List<Map<String, dynamic>>> categories = {
    "Produce": [
      {"name": "Onions (2 lbs)", "checked": false},
      {"name": "Tomatoes (1 lbs)", "checked": false},
      {"name": "Lettuce (1 head)", "checked": true},
    ],
    "Dairy & Eggs": [
      {"name": "Milk (1 carton)", "checked": false},
      {"name": "Cheddar Cheese (1 block)", "checked": false},
      {"name": "Eggs (1 dozen)", "checked": false},
    ],
    "Meat & Seafood": [
      {"name": "Ground Beef (1 lb)", "checked": false},
      {"name": "Chicken Breast (2 lbs)", "checked": false},
    ],
    "Pantry Staples": [
      {"name": "Taco Shells (1 box)", "checked": false},
      {"name": "Pasta (16 oz)", "checked": false},
    ],
  };

  void toggleItem(String category, int index) {
    setState(() {
      categories[category]![index]["checked"] =
          !categories[category]![index]["checked"];
    });
  }

  void addNewItem() {
    // هنا ممكن تضيف شاشة أو Dialog لإضافة عنصر جديد
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Add new item")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
        title: const Text(
          "Shopping List",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Colors.black87),
            onPressed: () {},
          )
        ],
      ),

      // ===== Body =====
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ✅ Green Info Box
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFDFF4E0),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(12),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Items from 'Chicken Alfredo' & 'Taco Night' recipes.",
                      style: TextStyle(color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 🛒 الأقسام
            for (var category in categories.keys) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    category,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              for (int i = 0; i < categories[category]!.length; i++)
                CheckboxListTile(
                  title: Text(
                    categories[category]![i]["name"],
                    style: TextStyle(
                      decoration: categories[category]![i]["checked"]
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: categories[category]![i]["checked"]
                          ? Colors.grey
                          : Colors.black87,
                    ),
                  ),
                  activeColor: Colors.green,
                  value: categories[category]![i]["checked"],
                  onChanged: (_) => toggleItem(category, i),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              const Divider(height: 10, thickness: 0.5),
            ],
          ],
        ),
      ),

      // ➕ زر إضافة عنصر
      floatingActionButton: FloatingActionButton(
        onPressed: addNewItem,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
      ),

    
    );
  }
}
