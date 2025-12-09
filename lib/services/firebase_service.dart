import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/pantry_item.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Collection reference
  CollectionReference get pantryCollection =>
      _firestore.collection('pantry_items');

  // 📥 جلب جميع العناصر
  Stream<List<PantryItem>> getPantryItems({String? category}) {
    Query query = pantryCollection.orderBy('addedDate', descending: true);

    if (category != null && category != 'all') {
      query = query.where('category', isEqualTo: category);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return PantryItem.fromFirestore(doc);
      }).toList();
    });
  }

  // ➕ إضافة عنصر جديد
  Future<void> addPantryItem(PantryItem item) async {
    try {
      await pantryCollection.add(item.toMap());
    } catch (e) {
      print('Error adding item: $e');
      rethrow;
    }
  }

  // ✏️ تحديث عنصر
  Future<void> updatePantryItem(String id, PantryItem item) async {
    try {
      await pantryCollection.doc(id).update(item.toMap());
    } catch (e) {
      print('Error updating item: $e');
      rethrow;
    }
  }

  // ❌ حذف عنصر
  Future<void> deletePantryItem(String id) async {
    try {
      await pantryCollection.doc(id).delete();
    } catch (e) {
      print('Error deleting item: $e');
      rethrow;
    }
  }

  // 📤 رفع صورة إلى Firebase Storage
  Future<String> uploadImage(File imageFile) async {
    try {
      String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      Reference ref = _storage.ref().child('pantry_images/$fileName.jpg');

      UploadTask uploadTask = ref.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;

      String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      rethrow;
    }
  }

  // 📸 اختيار صورة من المعرض
  Future<File?> pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      return File(image.path);
    }
    return null;
  }

  // 🔢 حساب الأيام المتبقية تلقائياً
  int calculateDaysLeft(DateTime expiryDate) {
    final now = DateTime.now();
    final difference = expiryDate.difference(now);
    return difference.inDays;
  }
}
