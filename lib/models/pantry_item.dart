import 'package:cloud_firestore/cloud_firestore.dart';

class PantryItem {
  String? id;
  String name;
  String quantity;
  int daysLeft;
  String category; // 'all', 'fridge', 'freezer'
  String? imageUrl;
  DateTime addedDate;
  DateTime? expiryDate;
  String userId; // مهم: لربط العنصر بالمستخدم

  PantryItem({
    this.id,
    required this.name,
    required this.quantity,
    required this.daysLeft,
    this.category = 'all',
    this.imageUrl,
    required this.addedDate,
    this.expiryDate,
    required this.userId,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'quantity': quantity,
      'daysLeft': daysLeft,
      'category': category,
      'imageUrl': imageUrl,
      'addedDate': Timestamp.fromDate(addedDate),
      'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
      'userId': userId, // مهم: تخزين ID المستخدم
    };
  }

  factory PantryItem.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return PantryItem(
      id: doc.id,
      name: data['name'] ?? '',
      quantity: data['quantity'] ?? '',
      daysLeft: data['daysLeft'] ?? 0,
      category: data['category'] ?? 'all',
      imageUrl: data['imageUrl'],
      addedDate: (data['addedDate'] as Timestamp).toDate(),
      expiryDate: data['expiryDate'] != null 
          ? (data['expiryDate'] as Timestamp).toDate() 
          : null,
      userId: data['userId'] ?? '', // استرجاع ID المستخدم
    );
  }
}