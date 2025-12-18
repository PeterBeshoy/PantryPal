// lib/shopping_list.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ShoppingListPage extends StatefulWidget {
  const ShoppingListPage({Key? key}) : super(key: key);

  @override
  State<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends State<ShoppingListPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _itemController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  
  String _selectedCategory = 'Grocery';
  bool _isLoading = false;

  // قائمة الفئات
  final List<String> _categories = [
    'Grocery',
    'Vegetables',
    'Fruits',
    'Dairy',
    'Meat',
    'Bakery',
    'Beverages',
    'Snacks',
    'Household',
    'Other'
  ];

  @override
  void dispose() {
    _itemController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  // إضافة عنصر جديد
  Future<void> _addItem() async {
    if (_itemController.text.trim().isEmpty) return;

    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    setState(() => _isLoading = true);

    try {
      await _firestore.collection('shopping_list').add({
        'item': _itemController.text.trim(),
        'quantity': _quantityController.text.trim().isNotEmpty 
            ? _quantityController.text.trim() 
            : '1',
        'category': _selectedCategory,
        'userId': userId,
        'createdAt': Timestamp.now(),
        'isCompleted': false,
      });

      _itemController.clear();
      _quantityController.clear();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Item added to list'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // تحديث حالة العنصر (مكتمل/غير مكتمل)
  Future<void> _toggleItem(String docId, bool currentStatus) async {
    try {
      await _firestore.collection('shopping_list').doc(docId).update({
        'isCompleted': !currentStatus,
      });
    } catch (e) {
      print('Error updating item: $e');
    }
  }

  // حذف عنصر
  Future<void> _deleteItem(String docId) async {
    try {
      await _firestore.collection('shopping_list').doc(docId).delete();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Item removed'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      print('Error deleting item: $e');
    }
  }

  // حذف جميع العناصر المكتملة - معدلة لتعمل مع الفهرس الموجود
  Future<void> _deleteCompletedItems() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    try {
      // نستخدم نفس الاستعلام الذي يعمل مع الفهرس الموجود
      final snapshot = await _firestore
          .collection('shopping_list')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      int deletedCount = 0;
      
      // نتحقق من العناصر محلياً
      for (var doc in snapshot.docs) {
        // ignore: unnecessary_cast
        final data = doc.data() as Map<String, dynamic>;
        if (data['isCompleted'] == true) {
          await doc.reference.delete();
          deletedCount++;
        }
      }

      if (deletedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed $deletedCount completed items'),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No completed items to remove'),
            backgroundColor: Colors.grey,
          ),
        );
      }
    } catch (e) {
      print('Error deleting completed items: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = _auth.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text('Shopping List'),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep, color: Colors.orange),
            onPressed: _deleteCompletedItems,
            tooltip: 'Clear completed items',
          ),
        ],
      ),
      body: Column(
        children: [
          // إضافة عنصر جديد
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _itemController,
                        decoration: InputDecoration(
                          labelText: 'Add new item',
                          prefixIcon: const Icon(Icons.add),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onSubmitted: (_) => _addItem(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 80,
                      child: TextField(
                        controller: _quantityController,
                        decoration: InputDecoration(
                          labelText: 'Qty',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: _categories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _addItem,
                      icon: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Icon(Icons.add),
                      label: const Text('Add'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(80, 50),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // قائمة العناصر
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // هذا الاستعلام يعمل مع الفهرس الموجود: userId + createdAt
              stream: _firestore
                  .collection('shopping_list')
                  .where('userId', isEqualTo: userId)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _buildEmptyList();
                }

                final items = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final doc = items[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final item = data['item'] ?? '';
                    final quantity = data['quantity'] ?? '';
                    final category = data['category'] ?? 'Other';
                    final isCompleted = data['isCompleted'] ?? false;

                    return _buildListItem(
                      context,
                      doc.id,
                      item,
                      quantity,
                      category,
                      isCompleted,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // تصميم عنصر في القائمة
  Widget _buildListItem(
    BuildContext context,
    String docId,
    String item,
    String quantity,
    String category,
    bool isCompleted,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Checkbox(
          value: isCompleted,
          onChanged: (value) => _toggleItem(docId, isCompleted),
          activeColor: Colors.green,
        ),
        title: Text(
          item,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            decoration: isCompleted ? TextDecoration.lineThrough : null,
            color: isCompleted ? Colors.grey : Colors.black,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getCategoryColor(category).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _getCategoryColor(category),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    category,
                    style: TextStyle(
                      fontSize: 12,
                      color: _getCategoryColor(category),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Qty: $quantity',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.grey),
          onPressed: () => _showDeleteDialog(docId),
        ),
      ),
    );
  }

  // واجهة فارغة
  Widget _buildEmptyList() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            size: 80,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          const Text(
            'Your shopping list is empty',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add items to get started',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // لون كل فئة
  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Grocery':
        return Colors.blue;
      case 'Vegetables':
        return Colors.green;
      case 'Fruits':
        return Colors.orange;
      case 'Dairy':
        return Colors.purple;
      case 'Meat':
        return Colors.red;
      case 'Bakery':
        return Colors.brown;
      case 'Beverages':
        return Colors.cyan;
      case 'Snacks':
        return Colors.amber;
      case 'Household':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  // تأكيد الحذف
  void _showDeleteDialog(String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Item'),
        content: const Text('Are you sure you want to remove this item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteItem(docId);
            },
            child: const Text(
              'Remove',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}