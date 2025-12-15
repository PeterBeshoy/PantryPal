import 'package:cloud_firestore/cloud_firestore.dart';

class PantryItem {
  final String? id;
  final String name;
  final String quantity;
  final int daysLeft;
  final String category;
  final String? imageUrl;
  final DateTime addedDate;
  final DateTime? expiryDate;
  final String userId;

  PantryItem({
    this.id,
    required this.name,
    required this.quantity,
    required this.daysLeft,
    required this.category,
    this.imageUrl,
    required this.addedDate,
    this.expiryDate,
    required this.userId,
  });

  // Convert PantryItem to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'quantity': quantity,
      'daysLeft': daysLeft,
      'category': category,
      'imageUrl': imageUrl ?? '',
      'addedDate': Timestamp.fromDate(addedDate),
      'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
      'userId': userId,
    };
  }

  // Create PantryItem from Firestore Map
  factory PantryItem.fromMap(Map<String, dynamic> map, String documentId) {
    return PantryItem(
      id: documentId,
      name: map['name'] ?? '',
      quantity: map['quantity'] ?? '',
      daysLeft: map['daysLeft'] ?? 0,
      category: map['category'] ?? 'all',
      imageUrl: map['imageUrl'] != null && map['imageUrl'].toString().isNotEmpty 
          ? map['imageUrl'] 
          : null,
      addedDate: map['addedDate'] != null 
          ? (map['addedDate'] as Timestamp).toDate() 
          : DateTime.now(),
      expiryDate: map['expiryDate'] != null 
          ? (map['expiryDate'] as Timestamp).toDate() 
          : null,
      userId: map['userId'] ?? '',
    );
  }

  // Create a copy with modified fields
  PantryItem copyWith({
    String? id,
    String? name,
    String? quantity,
    int? daysLeft,
    String? category,
    String? imageUrl,
    DateTime? addedDate,
    DateTime? expiryDate,
    String? userId,
  }) {
    return PantryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      daysLeft: daysLeft ?? this.daysLeft,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      addedDate: addedDate ?? this.addedDate,
      expiryDate: expiryDate ?? this.expiryDate,
      userId: userId ?? this.userId,
    );
  }

  @override
  String toString() {
    return 'PantryItem(id: $id, name: $name, quantity: $quantity, daysLeft: $daysLeft, category: $category, imageUrl: $imageUrl)';
  }
}