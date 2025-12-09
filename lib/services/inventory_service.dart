import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../models/pantry_item.dart';

class InventoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection reference لكل مستخدم
  CollectionReference get _pantryCollection => 
      _firestore.collection('pantry_items');

  // 📥 جلب عناصر المستخدم الحالي فقط
  // استبدل دالة getCurrentUserPantryItems بهذا:

Stream<List<PantryItem>> getCurrentUserPantryItems({String? category}) {
  String? userId = _auth.currentUser?.uid;
  if (userId == null) return Stream.value([]);

  // Single field query فقط - لا يحتاج فهرس مركب
  Query query = _pantryCollection.where('userId', isEqualTo: userId);

  return query.snapshots().map((snapshot) {
    List<PantryItem> items = snapshot.docs.map((doc) {
      return PantryItem.fromFirestore(doc);
    }).toList();
    
    // الترتيب يدوياً
    items.sort((a, b) => b.addedDate.compareTo(a.addedDate));
    
    // التصفية يدوياً أيضاً
    if (category != null && category != 'all') {
      items = items.where((item) => item.category == category).toList();
    }
    
    return items;
  });
}

  // ➕ إضافة عنصر جديد للمستخدم الحالي
  Future<void> addPantryItem(PantryItem item) async {
    try {
      String? userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not logged in');
      
      item.userId = userId; // تعيين userId
      await _pantryCollection.add(item.toMap());
    } catch (e) {
      print('Error adding item: $e');
      throw e;
    }
  }

  // ❌ حذف عنصر (التحقق من ملكية المستخدم)
  Future<void> deletePantryItem(String id) async {
    try {
      String? userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not logged in');
      
      await _pantryCollection.doc(id).delete();
    } catch (e) {
      print('Error deleting item: $e');
      throw e;
    }
  }

  // 📤 رفع صورة إلى Firebase Storage
  Future<String> uploadImage(File imageFile) async {
    try {
      String userId = _auth.currentUser?.uid ?? 'anonymous';
      String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference ref = _storage.ref().child('users/$userId/pantry_images/$fileName');
      
      UploadTask uploadTask = ref.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;
      
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      print('Error uploading image: $e');
      throw e;
    }
  }

  // 📸 اختيار صورة من المعرض
  Future<File?> pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    return image != null ? File(image.path) : null;
  }

  // 🔢 حساب الأيام المتبقية
  int calculateDaysLeft(DateTime expiryDate) {
    final now = DateTime.now();
    final difference = expiryDate.difference(now);
    return difference.inDays;
  }
}