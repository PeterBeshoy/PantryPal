import 'package:app_project/preimum.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'inventory.dart';
import 'recipes.dart';
import 'list.dart';
import 'profile.dart';
import 'package:app_project/services/inventory_service.dart';
import 'dart:async';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _userName = 'User';
  late final InventoryService _inventoryService;

  int _totalItems = 0;
  int _expiringSoonItems = 0;
  int _recipesAvailable = 3;
  List<Map<String, dynamic>> _recentItems = [];
  List<Map<String, dynamic>> _expiringItems = [];

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _updateDaysLeft();
    _loadStatistics();
    _inventoryService = InventoryService();

    Timer.periodic(const Duration(hours: 24), (timer) {
      if (mounted) {
        _updateDaysLeft();
      } else {
        timer.cancel();
      }
    });
  }

  void _loadUserName() async {
    final user = _auth.currentUser;
    if (user != null) {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (userDoc.exists) {
        final firstName = userDoc.data()?['firstName'] as String?;
        setState(() {
          _userName = firstName ?? 'User';
        });
      }
    }
  }

  Future<void> _updateDaysLeft() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    try {
      print('🔄 Updating days left for all items...');

      final snapshot = await _firestore
          .collection('pantry_items')
          .where('userId', isEqualTo: userId)
          .get();

      final now = DateTime.now();
      final batch = _firestore.batch();

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final expiryDate = (data['expiryDate'] as Timestamp?)?.toDate();

        if (expiryDate != null) {
          final difference = expiryDate.difference(now).inDays;
          final newDaysLeft = difference >= 0 ? difference : 0;

          batch.update(doc.reference, {'daysLeft': newDaysLeft});
        }
      }

      await batch.commit();
      print('✅ Days left updated successfully');
    } catch (e) {
      print('❌ Error updating days left: $e');
    }
  }

  void _loadStatistics() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    print('🔄 Loading statistics for user: $userId');

    _firestore
        .collection('pantry_items')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .listen((QuerySnapshot snapshot) {
      print('📊 Received ${snapshot.docs.length} items');

      if (mounted) {
        int total = snapshot.docs.length;
        int expiringSoon = 0;
        List<DocumentSnapshot> sortedByDate = [];
        List<DocumentSnapshot> expiringDocs = [];

        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;

          final daysLeft = data['daysLeft'] as int? ?? 999;
          if (daysLeft <= 7 && daysLeft > 0) {
            expiringSoon++;
          }

          if (daysLeft <= 30 && daysLeft > 0) {
            expiringDocs.add(doc);
          }

          sortedByDate.add(doc);
        }
        sortedByDate.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aDate =
              (aData['addedDate'] as Timestamp?)?.toDate() ?? DateTime.now();
          final bDate =
              (bData['addedDate'] as Timestamp?)?.toDate() ?? DateTime.now();
          return bDate.compareTo(aDate);
        });

        expiringDocs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aDays = aData['daysLeft'] as int? ?? 999;
          final bDays = bData['daysLeft'] as int? ?? 999;
          return aDays.compareTo(bDays);
        });

   
        List<Map<String, dynamic>> recentItems = [];
        for (var i = 0; i < 3 && i < sortedByDate.length; i++) {
          final doc = sortedByDate[i];
          final data = doc.data() as Map<String, dynamic>;
          recentItems.add({
            'name': data['name'] as String? ?? 'Unnamed Item',
            'quantity': data['quantity'] as String? ?? '',
            'imageUrl': data['imageUrl'] as String?,
          });
        }
        List<Map<String, dynamic>> expiringItems = [];
        for (var i = 0; i < 3 && i < expiringDocs.length; i++) {
          final doc = expiringDocs[i];
          final data = doc.data() as Map<String, dynamic>;
          final daysLeft = data['daysLeft'] as int? ?? 0;
          expiringItems.add({
            'name': data['name'] as String? ?? 'Unnamed Item',
            'date': _formatExpiryDate(data['expiryDate']),
            'daysLeft': daysLeft,
            'color': _getExpiryColor(daysLeft),
          });
        }

        setState(() {
          _totalItems = total;
          _expiringSoonItems = expiringSoon;
          _recentItems = recentItems;
          _expiringItems = expiringItems;
        });

        print('✅ Statistics updated: Total=$total, Expiring=$expiringSoon');
        print('   Expiring items to show: ${expiringItems.length}');
      }
    }, onError: (error) {
      print('❌ Error loading statistics: $error');
    });
  }

  String _formatExpiryDate(dynamic date) {
    if (date == null) return 'No expiry date';
    try {
      if (date is Timestamp) {
        final expiryDate = date.toDate();
        return 'Expires ${expiryDate.day}/${expiryDate.month}/${expiryDate.year}';
      }
      return 'Invalid date';
    } catch (e) {
      return 'Date error';
    }
  }

  Color _getExpiryColor(int daysLeft) {
    if (daysLeft <= 2) return Colors.red.shade600;
    if (daysLeft <= 5) return Colors.orange.shade700;
    if (daysLeft <= 10) return Colors.yellow.shade700;
    return Colors.green.shade700;
  }

  // ignore: unused_element
  Color _getExpiryBackgroundColor(int daysLeft) {
    if (daysLeft <= 2) return Colors.red.shade100;
    if (daysLeft <= 5) return Colors.orange.shade100;
    if (daysLeft <= 10) return Colors.yellow.shade100;
    return Colors.green.shade100;
  }

  // ignore: unused_element
  String _extractNameFromEmail(String email) {
    if (email.isEmpty) return 'User';
    String namePart = email.split('@').first;
    if (namePart.isNotEmpty) {
      namePart =
          namePart[0].toUpperCase() + namePart.substring(1).toLowerCase();
    }
    namePart = namePart.replaceAll(RegExp(r'[0-9._]'), ' ');
    return namePart.trim().isNotEmpty ? namePart.trim() : 'User';
  }

  @override
  Widget build(BuildContext context) {
    final homeContent = _HomeContent(
      userName: _userName,
      totalItems: _totalItems,
      expiringSoonItems: _expiringSoonItems,
      recipesAvailable: _recipesAvailable,
      recentItems: _recentItems,
      expiringItems: _expiringItems,
      onAddItem: () {
        showDialog(
          context: context,
          builder: (_) => AddItemDialog(
            inventoryService: _inventoryService,
          ),
        );
      },
    );

    final List<Widget> pages = [
      homeContent,
      const InventoryScreen(),
      const PremiumFeaturePage(),
      const ProfilePage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(child: pages[_selectedIndex]),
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
          BottomNavigationBarItem(
              icon: Icon(Icons.inventory), label: 'Inventory'),
          BottomNavigationBarItem(
              icon: Icon(Icons.workspace_premium_sharp), label: 'Premium'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  final String userName;
  final int totalItems;
  final int expiringSoonItems;
  final int recipesAvailable;
  final List<Map<String, dynamic>> recentItems;
  final List<Map<String, dynamic>> expiringItems;
  final VoidCallback onAddItem;

  const _HomeContent({
    required this.userName,
    required this.totalItems,
    required this.expiringSoonItems,
    required this.recipesAvailable,
    required this.recentItems,
    required this.expiringItems,
    required this.onAddItem,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.waving_hand, color: Colors.amber, size: 28),
              const SizedBox(width: 8),
              Text(
                'Hello, $userName!',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            totalItems == 0
                ? 'Start adding items to your pantry'
                : 'You have $totalItems items in your pantry',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _statCard(
                  'Total Items',
                  totalItems.toString(),
                  Colors.white,
                  icon: Icons.shopping_basket,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  'Expiring Soon',
                  expiringSoonItems.toString(),
                  expiringSoonItems > 0 ? Colors.red.shade50 : Colors.white,
                  textColor: expiringSoonItems > 0
                      ? Colors.red.shade700
                      : Colors.black,
                  icon: Icons.warning,
                  showAlert: expiringSoonItems > 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _statCard(
            'Recipes Available',
            recipesAvailable.toString(),
            Colors.white,
            icon: Icons.menu_book,
          ),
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
                onTap: onAddItem,
              ),
              _actionButton(
                context,
                Icons.menu_book,
                'Recipes',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const RecipesPage()),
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
                    MaterialPageRoute(
                        builder: (context) => const ShoppingListPage()),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          const Text(
            'Recently Added',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 130,
            child: recentItems.isEmpty
                ? _buildEmptyState(
                    icon: Icons.add_circle_outline,
                    message: 'No recent items',
                    action: 'Add your first item',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Go to Inventory to add items'),
                        ),
                      );
                    },
                  )
                : ListView(
                    scrollDirection: Axis.horizontal,
                    children: recentItems.map((item) {
                      return _itemCard(
                        item['name'] ?? 'Unnamed',
                        item['quantity'] ?? '',
                        item['imageUrl'] ??
                            'https://cdn-icons-png.flaticon.com/512/891/891419.png',
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 24),

          const Text(
            'Expiring Soon',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          expiringItems.isEmpty
              ? _buildEmptyState(
                  icon: Icons.event_available,
                  message: 'No items expiring soon',
                  subMessage: 'Great job managing your pantry!',
                  isSuccess: true,
                )
              : Column(
                  children: expiringItems.map((item) {
                    return _expiringItem(
                      item['name'] ?? 'Unnamed',
                      item['date'] ?? 'No date',
                      '${item['daysLeft']} days left',
                      _getExpiryBackgroundColor(item['daysLeft']),
                      item['color'],
                    );
                  }).toList(),
                ),
        ],
      ),
    );
  }

  Color _getExpiryBackgroundColor(int daysLeft) {
    if (daysLeft <= 2) return Colors.red.shade100;
    if (daysLeft <= 5) return Colors.orange.shade100;
    if (daysLeft <= 10) return Colors.yellow.shade100;
    return Colors.green.shade100;
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    String? action,
    String? subMessage,
    bool isSuccess = false,
    VoidCallback? onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 48,
            color: isSuccess ? Colors.green : Colors.grey,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (subMessage != null) ...[
            const SizedBox(height: 4),
            Text(
              subMessage,
              style: TextStyle(
                color: isSuccess ? Colors.green : Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
          if (action != null && onTap != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: Colors.green,
              ),
              child: Text(action),
            ),
          ],
        ],
      ),
    );
  }

  static Widget _statCard(
    String title,
    String value,
    Color color, {
    Color textColor = Colors.black,
    IconData? icon,
    bool showAlert = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border:
            showAlert ? Border.all(color: Colors.red.shade300, width: 1) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon,
                    size: 18,
                    color: showAlert ? Colors.red.shade700 : Colors.grey),
                const SizedBox(width: 6),
              ],
              Text(
                title,
                style: TextStyle(
                  color: textColor.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
              if (showAlert) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: Colors.red.shade700,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _actionButton(
    BuildContext context,
    IconData icon,
    String label, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300, width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.green, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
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
          Text(
            name.length > 12 ? '${name.substring(0, 12)}...' : name,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            details.length > 15 ? '${details.substring(0, 15)}...' : details,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  static Widget _expiringItem(
    String name,
    String date,
    String daysLeft,
    Color bgColor,
    Color textColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: bgColor.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: textColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.length > 20 ? '${name.substring(0, 20)}...' : name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              daysLeft,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
