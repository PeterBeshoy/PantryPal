import 'package:flutter/material.dart';

class RecipesPage extends StatelessWidget {
  const RecipesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F1DE),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F1DE),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "My Recipes",
          style: TextStyle(
            color: Color(0xFF3D405B),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search bar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: const TextField(
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search, color: Color(0xFF3D405B)),
                  hintText: "Search recipes, ingredients...",
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Filter Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilterButton(text: "All", selected: true),
                const SizedBox(width: 8),
                FilterButton(text: "Can Make Now", selected: false),
                const SizedBox(width: 8),
                FilterButton(text: "Favorites", selected: false),
              ],
            ),
            const SizedBox(height: 20),

            // Recipe Cards
            RecipeCard(
              imageUrl:
                  "https://th.bing.com/th/id/R.76da607f6b4006fa0464286e12a8598f?rik=padw6ltxEXze7A&pid=ImgRaw&r=0",
              title: "Spicy Tomato Pasta",
              rating: "4.5",
              time: "30 min",
              progress: 85,
              ingredientsText: "You have 6 of 7 ingredients",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PastaDetailPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            RecipeCard(
              imageUrl:
                  "https://th.bing.com/th/id/R.58a7e7b46d6ee68d16ad293cf56d3b25?rik=ClIddEywDG51%2bg&pid=ImgRaw&r=0",
              title: "Blueberry Pancakes",
              rating: "4.8",
              time: "20 min",
              progress: 100,
              ingredientsText: "You have all 5 ingredients!",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PancakeDetailPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            RecipeCard(
              imageUrl:
                  "https://betterhomerecipes.com/wp-content/uploads/2025/03/One-Pan-Lemon-Herb-Chicken.webp",
              title: "Lemon Herb Chicken",
              rating: "4.3",
              time: "45 min",
              progress: 40,
              ingredientsText: "You have 4 of 10 ingredients",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChickenDetailPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

//====================== Filter Button ======================
class FilterButton extends StatelessWidget {
  final String text;
  final bool selected;
  const FilterButton({super.key, required this.text, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:
            selected ? const Color(0xFFE07A5F) : Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          color: selected ? Colors.white : const Color(0xFF3D405B),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

//====================== Recipe Card ======================
class RecipeCard extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String rating;
  final String time;
  final int progress;
  final String ingredientsText;
  final VoidCallback onTap;

  const RecipeCard({
    super.key,
    required this.imageUrl,
    required this.title,
    required this.rating,
    required this.time,
    required this.progress,
    required this.ingredientsText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: Image.network(
                imageUrl,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3D405B))),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star,
                          color: Color(0xFFF2CC8F), size: 18),
                      const SizedBox(width: 4),
                      Text(rating,
                          style: const TextStyle(
                              color: Color(0xFF81B29A),
                              fontWeight: FontWeight.w500)),
                      const SizedBox(width: 12),
                      const Icon(Icons.timer_outlined,
                          color: Color(0xFF81B29A), size: 18),
                      const SizedBox(width: 4),
                      Text(time,
                          style: const TextStyle(
                              color: Color(0xFF81B29A),
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(ingredientsText,
                      style: const TextStyle(
                        color: Color(0xFFE07A5F),
                        fontSize: 13,
                      )),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress / 100,
                      minHeight: 5,
                      backgroundColor: Colors.grey.shade200,
                      color: const Color(0xFFE07A5F),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//====================== Details Page Template ======================
class RecipeDetailTemplate extends StatelessWidget {
  final String title;
  final String imageUrl;
  final String time;
  final String difficulty;
  final String servings;
  final List<Map<String, dynamic>> ingredients;

  const RecipeDetailTemplate({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.time,
    required this.difficulty,
    required this.servings,
    required this.ingredients,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(title,
            style: const TextStyle(
                color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: const [
          Icon(Icons.favorite_border, color: Colors.red),
          SizedBox(width: 12),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(imageUrl, fit: BoxFit.cover),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                InfoBox(label: "Time", value: time),
                InfoBox(label: "Difficulty", value: difficulty),
                InfoBox(label: "Servings", value: servings),
              ],
            ),
            const SizedBox(height: 20),
            const TabSection(),
            const SizedBox(height: 10),
            for (var item in ingredients)
              IngredientItem(
                name: item["name"],
                status: item["status"],
              ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE07A5F),
                padding:
                    const EdgeInsets.symmetric(horizontal: 60, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text(
                "Start Cooking",
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InfoBox extends StatelessWidget {
  final String label;
  final String value;
  const InfoBox({super.key, required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }
}

class TabSection extends StatelessWidget {
  const TabSection({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1DE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                  child: Text("Ingredients",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3D405B)))),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              child: const Center(
                  child: Text("Instructions",
                      style: TextStyle(color: Color(0xFF3D405B)))),
            ),
          ),
        ],
      ),
    );
  }
}

class IngredientItem extends StatelessWidget {
  final String name;
  final String status;
  const IngredientItem({super.key, required this.name, required this.status});
  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    switch (status) {
      case "In Pantry":
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case "Low Stock":
        icon = Icons.warning_amber_rounded;
        color = Colors.orange;
        break;
      default:
        icon = Icons.cancel;
        color = Colors.red;
    }
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(name),
      subtitle: Text(status, style: TextStyle(color: color)),
      trailing: status == "Missing"
          ? const Text("Add to List",
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))
          : null,
    );
  }
}

//====================== Individual Recipe Details ======================
class PastaDetailPage extends StatelessWidget {
  const PastaDetailPage({super.key});
  @override
  Widget build(BuildContext context) {
    return const RecipeDetailTemplate(
      title: "Spicy Tomato Pasta",
      imageUrl:
          "https://th.bing.com/th/id/R.76da607f6b4006fa0464286e12a8598f?rik=padw6ltxEXze7A&pid=ImgRaw&r=0",
      time: "30 min",
      difficulty: "Easy",
      servings: "4",
      ingredients: [
        {"name": "400g - Spaghetti", "status": "In Pantry"},
        {"name": "2 cloves - Garlic", "status": "Low Stock"},
        {"name": "1 can - Crushed Tomatoes", "status": "Missing"},
        {"name": "1/2 cup - Fresh Basil", "status": "In Pantry"},
      ],
    );
  }
}

class PancakeDetailPage extends StatelessWidget {
  const PancakeDetailPage({super.key});
  @override
  Widget build(BuildContext context) {
    return const RecipeDetailTemplate(
      title: "Blueberry Pancakes",
      imageUrl:
          "https://th.bing.com/th/id/R.58a7e7b46d6ee68d16ad293cf56d3b25?rik=ClIddEywDG51%2bg&pid=ImgRaw&r=0",
      time: "20 min",
      difficulty: "Medium",
      servings: "3",
      ingredients: [
        {"name": "2 cups - Flour", "status": "In Pantry"},
        {"name": "1 cup - Milk", "status": "In Pantry"},
        {"name": "1 tbsp - Sugar", "status": "Low Stock"},
        {"name": "Blueberries", "status": "In Pantry"},
      ],
    );
  }
}

class ChickenDetailPage extends StatelessWidget {
  const ChickenDetailPage({super.key});
  @override
  Widget build(BuildContext context) {
    return const RecipeDetailTemplate(
      title: "Lemon Herb Chicken",
      imageUrl:
          "https://betterhomerecipes.com/wp-content/uploads/2025/03/One-Pan-Lemon-Herb-Chicken.webp",
      time: "45 min",
      difficulty: "Hard",
      servings: "2",
      ingredients: [
        {"name": "2 Chicken Breasts", "status": "In Pantry"},
        {"name": "1 Lemon", "status": "Low Stock"},
        {"name": "Garlic Cloves", "status": "Missing"},
        {"name": "Olive Oil", "status": "In Pantry"},
      ],
    );
  }
}
