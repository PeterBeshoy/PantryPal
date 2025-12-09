import 'package:app_project/preimum.dart';
import 'package:flutter/material.dart';
import 'inventory.dart';  // هذا الملف الجديد مع Firebase
import 'recipes.dart';
import 'list.dart';
import 'profile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const _HomeContent(),
    const InventoryScreen(),  // تأكد أن هذا هو الملف الجديد
    const PremiumFeaturePage(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(child: _pages[_selectedIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.inventory), label: 'Inventory'),
          BottomNavigationBarItem(icon: Icon(Icons.workspace_premium_sharp), label: 'Premium'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

// محتوى صفحة الـ Home نفسها
class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hello, Alex!',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Top stats
          Row(
            children: [
              Expanded(
                child: _statCard('Total Items', '82', Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard('Expiring Soon', '5', Colors.red.shade50,
                    textColor: Colors.red.shade700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _statCard('Recipes Available', '12', Colors.white),
          const SizedBox(height: 24),

          // Quick actions
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.9,
            children: [
              _actionButton(
                context,
                Icons.add,
                'Add Item',
                onTap: () {
                  // هذا الزر سينتقل مباشرة لتبويب Inventory مع فتح نافذة الإضافة
                  _navigateToInventoryWithAdd(context);
                },
              ),
              _actionButton(
                context,
                Icons.menu_book,
                'Recipes',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const RecipesPage()),
                  );
                },
              ),
              _actionButton(
                context,
                Icons.list_alt,
                'Shopping List',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ShoppingListPage()),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Recently Added
          const Text(
            'Recently Added',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _itemCard('Milk', '1 Gallon',
                    'https://tiermaker.com/images/templates/new-milk-template-1432561/14325611640787343.png'),
                _itemCard('Bread', '1 Loaf',
                    'https://i.ytimg.com/vi/7lgyK_p1Nhw/maxresdefault.jpg'),
                _itemCard('Cheese', '200g',
                    'https://www.thespruceeats.com/thmb/cb9HA2RWE9doa-IBN6Wxt9GLdYM=/750x0/filters:no_upscale():max_bytes(150000):strip_icc()/can-i-freeze-cheese-1327672-never-be-frozen-5c93e9f646e0fb0001d0a9e5.jpg'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Expiring Soon
          const Text(
            'Expiring Soon',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _expiringItem(
            'Organic Milk',
            'Best by Dec 25',
            '2 days left',
            Colors.red.shade100,
            Colors.red.shade600,
          ),
          _expiringItem(
            'Bananas',
            'Purchased Dec 20',
            '3 days left',
            Colors.orange.shade100,
            Colors.orange.shade700,
          ),
          _expiringItem(
            'Greek Yogurt',
            'Best by Dec 28',
            '6 days left',
            Colors.green.shade100,
            Colors.green.shade700,
          ),
        ],
      ),
    );
  }

  // دالة مساعدة للانتقال إلى Inventory مع فتح نافذة الإضافة
  void _navigateToInventoryWithAdd(BuildContext context) {
    // هذه دالة تحتاج أن تكون داخل Stateful widget
    // سنقوم بحل هذا بطريقة مختلفة
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Go to Inventory tab to add items'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  static Widget _statCard(String title, String value, Color color,
      {Color textColor = Colors.black}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: textColor.withOpacity(0.7))),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _actionButton(BuildContext context, IconData icon, String label,
      {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.green, size: 28),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  static Widget _itemCard(String name, String details, String imageUrl) {
    return Container(
      width: 110,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 70,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              image: DecorationImage(
                image: NetworkImage(imageUrl),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(details, style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }

  static Widget _expiringItem(
      String name, String date, String daysLeft, Color bgColor, Color textColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.local_grocery_store, color: Colors.green),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(date, style: const TextStyle(color: Colors.black54)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(daysLeft,
                style:
                    TextStyle(color: textColor, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}