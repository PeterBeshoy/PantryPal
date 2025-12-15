
import 'dart:io';

import 'package:flutter/material.dart';
// ignore: unused_import
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/inventory_service.dart';
import '../models/pantry_item.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final InventoryService _inventoryService = InventoryService();
  String selectedCategory = 'all';
  TextEditingController searchController = TextEditingController();
  List<PantryItem> _allItems = [];
  List<PantryItem> _filteredItems = [];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _applySearchFilter() {
    if (searchController.text.isEmpty) {
      setState(() {
        _filteredItems = _allItems;
      });
    } else {
      setState(() {
        _filteredItems = _allItems.where((item) {
          return item.name.toLowerCase().contains(
                searchController.text.toLowerCase(),
              );
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "My Pantry",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔍 Search bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      decoration: const InputDecoration(
                        hintText: "Search for an item...",
                        border: InputBorder.none,
                      ),
                      onChanged: (value) => _applySearchFilter(),
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.mic_none, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 🧊 Filter buttons
            Row(
              children: [
                _filterButton("All", 'all'),
                const SizedBox(width: 8),
                _filterButton("Fridge", 'fridge', icon: Icons.kitchen),
                const SizedBox(width: 8),
                _filterButton("Freezer", 'freezer', icon: Icons.ac_unit),
              ],
            ),
            const SizedBox(height: 20),

            // 🧺 Item list from Firebase
            Expanded(
              child: StreamBuilder<List<PantryItem>>(
                stream: _inventoryService.getCurrentUserPantryItems(
                  category: selectedCategory == 'all' ? null : selectedCategory,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Error: ${snapshot.error}'),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return _buildEmptyState();
                  }

                  _allItems = snapshot.data!;
                  if (_filteredItems.isEmpty) {
                    _filteredItems = _allItems;
                  }

                  // تصفية حسب الفئة المحددة
                  if (selectedCategory != 'all') {
                    _filteredItems = _allItems
                        .where((item) => item.category == selectedCategory)
                        .toList();
                  } else {
                    _filteredItems = _allItems;
                  }

                  // تطبيق البحث بعد التصفية بالفئة
                  if (searchController.text.isNotEmpty) {
                    _filteredItems = _filteredItems.where((item) {
                      return item.name.toLowerCase().contains(
                            searchController.text.toLowerCase(),
                          );
                    }).toList();
                  }

                  if (_filteredItems.isEmpty) {
                    return _buildNoItemsInCategory();
                  }

                  return ListView.builder(
                    itemCount: _filteredItems.length,
                    itemBuilder: (context, index) {
                      return _PantryItemCard(
                        item: _filteredItems[index],
                        onDelete: () => _deleteItem(_filteredItems[index]),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // ➕ Floating Add button
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: () => _showAddItemDialog(context),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.kitchen_outlined, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'Your pantry is empty',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          Text(
            'Tap + to add items',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildNoItemsInCategory() {
    String categoryText = selectedCategory == 'fridge'
        ? 'Fridge'
        : selectedCategory == 'freezer'
            ? 'Freezer'
            : 'All';

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            selectedCategory == 'fridge'
                ? Icons.kitchen
                : selectedCategory == 'freezer'
                    ? Icons.ac_unit
                    : Icons.kitchen_outlined,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            'No items in $categoryText',
            style: const TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            selectedCategory == 'all'
                ? 'Try adding some items first'
                : 'Try adding items to $categoryText',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _showAddItemDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Add Item'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // 🟢 Filter button
  Widget _filterButton(String label, String category, {IconData? icon}) {
    bool active = selectedCategory == category;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedCategory = category;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.green : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? Colors.green : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            if (icon != null)
              Icon(icon,
                  size: 18,
                  color: active ? Colors.white : Colors.grey.shade700),
            if (icon != null) const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🗑️ حذف عنصر
  Future<void> _deleteItem(PantryItem item) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Are you sure you want to delete "${item.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _inventoryService.deletePantryItem(item.id!);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${item.name} deleted successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // ➕ إظهار نافذة إضافة عنصر
  void _showAddItemDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddItemDialog(inventoryService: _inventoryService),
    );
  }
}

// 🧾 Custom widget for items
class _PantryItemCard extends StatelessWidget {
  final PantryItem item;
  final VoidCallback onDelete;

  const _PantryItemCard({
    required this.item,
    required this.onDelete,
  });

  Color _getDaysLeftColor() {
    if (item.daysLeft <= 2) return Colors.red;
    if (item.daysLeft <= 5) return Colors.orange;
    if (item.daysLeft <= 10) return Colors.yellow.shade700;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // 🕒 Expiration info
          Container(
            width: 6,
            height: 60,
            decoration: BoxDecoration(
              color: _getDaysLeftColor(),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),

          // 📦 Item details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Expires in ${item.daysLeft} days",
                  style: TextStyle(
                    color: _getDaysLeftColor(),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  item.quantity,
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),

          // 🖼️ Image
          if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: item.imageUrl!,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  width: 60,
                  height: 60,
                  color: Colors.grey.shade200,
                ),
                errorWidget: (context, url, error) => const Icon(Icons.error),
              ),
            )
          else
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.kitchen, color: Colors.grey),
            ),

          // 🗑️ Delete button
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.grey),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

// ➕ Dialog for adding new item
class AddItemDialog extends StatefulWidget {
  final InventoryService inventoryService;

  const AddItemDialog({super.key, required this.inventoryService});

  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  String _selectedCategory = 'all';
  String _selectedUnit = 'kg'; // إضافة اختيار الوحدة
  DateTime? _expiryDate;
  File? _selectedImage;
  String? _imageUrl;

  // قائمة الوحدات المتاحة
  final List<String> _units = ['kg', 'g', 'L', 'ml', 'piece', 'box', 'pack'];

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  // تحقق من أن الاسم يحتوي على حروف فقط (بدون أرقام)
  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter item name';
    }
    
    // التحقق من وجود أرقام في الاسم
    final hasNumbers = RegExp(r'\d').hasMatch(value);
    if (hasNumbers) {
      return 'Item name should contain only letters';
    }
    
    return null;
  }

  // تحقق من أن الكمية تحتوي على أرقام فقط
  String? _validateQuantity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter quantity';
    }
    
    // التحقق من وجود حروف في الكمية
    final hasLetters = RegExp(r'[a-zA-Z]').hasMatch(value);
    if (hasLetters) {
      return 'Quantity should contain only numbers';
    }
    
    // تحقق من أن القيمة رقمية
    final numericValue = double.tryParse(value);
    if (numericValue == null) {
      return 'Please enter a valid number';
    }
    
    if (numericValue <= 0) {
      return 'Quantity must be greater than 0';
    }
    
    return null;
  }

  // دالة لتحويل الكمية والوحدة إلى نص مناسب
  String _formatQuantity(String quantity, String unit) {
    return '$quantity $unit';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Item'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Item Name - حروف فقط
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Item Name',
                  hintText: 'e.g., Apple, Milk, Bread',
                  prefixIcon: Icon(Icons.kitchen),
                ),
                validator: _validateName,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),

              // Quantity with unit - أرقام فقط مع اختيار الوحدة
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _quantityController,
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        hintText: 'e.g., 2',
                        prefixIcon: Icon(Icons.scale),
                      ),
                      keyboardType: TextInputType.number,
                      validator: _validateQuantity,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: DropdownButtonFormField<String>(
                      value: _selectedUnit,
                      decoration: const InputDecoration(
                        labelText: 'Unit',
                      ),
                      items: _units.map((String unit) {
                        return DropdownMenuItem<String>(
                          value: unit,
                          child: Text(unit),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedUnit = value!;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Category
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'fridge', child: Text('Fridge')),
                  DropdownMenuItem(value: 'freezer', child: Text('Freezer')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value!;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Expiry Date
              Row(
                children: [
                  const Icon(Icons.calendar_today, color: Colors.grey),
                  const SizedBox(width: 8),
                  const Text('Expiry Date:'),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate:
                              DateTime.now().add(const Duration(days: 7)),
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date != null) {
                          setState(() {
                            _expiryDate = date;
                          });
                        }
                      },
                      child: Text(
                        _expiryDate != null
                            ? '${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}'
                            : 'Select Date',
                        style: TextStyle(
                          color: _expiryDate != null
                              ? Colors.green
                              : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Image upload
              if (_selectedImage != null)
                Column(
                  children: [
                    Image.file(_selectedImage!, height: 100),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        final image = await widget.inventoryService.pickImage();
                        if (image != null) {
                          setState(() {
                            _selectedImage = image;
                          });
                        }
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Change Image'),
                    ),
                  ],
                )
              else if (_imageUrl != null)
                Column(
                  children: [
                    CachedNetworkImage(imageUrl: _imageUrl!, height: 100),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        final image = await widget.inventoryService.pickImage();
                        if (image != null) {
                          setState(() {
                            _selectedImage = image;
                            _imageUrl = null;
                          });
                        }
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Change Image'),
                    ),
                  ],
                )
              else
                ElevatedButton.icon(
                  onPressed: () async {
                    final image = await widget.inventoryService.pickImage();
                    if (image != null) {
                      setState(() {
                        _selectedImage = image;
                      });
                    }
                  },
                  icon: const Icon(Icons.image),
                  label: const Text('Add Image'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade200,
                    foregroundColor: Colors.black87,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: () async {
            if (_formKey.currentState!.validate()) {
              try {
                // Upload image if exists
                if (_selectedImage != null) {
                  _imageUrl = await widget.inventoryService
                      .uploadImage(_selectedImage!);
                }

                // Calculate days left
                int daysLeft = 30; // default
                if (_expiryDate != null) {
                  daysLeft =
                      widget.inventoryService.calculateDaysLeft(_expiryDate!);
                }

                // Create item with formatted quantity
                final formattedQuantity =
                    _formatQuantity(_quantityController.text, _selectedUnit);

                final newItem = PantryItem(
                  name: _nameController.text.trim(),
                  quantity: formattedQuantity,
                  daysLeft: daysLeft,
                  category: _selectedCategory,
                  imageUrl: _imageUrl,
                  addedDate: DateTime.now(),
                  expiryDate: _expiryDate,
                  userId: '',
                );

                // Add to Firebase
                await widget.inventoryService.addPantryItem(newItem);

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        '${newItem.name} added successfully to $_selectedCategory!'),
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
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),
          child: const Text('Add Item'),
        ),
      ],
    );
  }
}
