import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class FirebaseRepos {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  // Cloudinary setup
  final CloudinaryPublic _cloudinary = CloudinaryPublic(
    'dgkzb0qba',           // Your Cloud Name
    'flutter_uploads',     // Your Upload Preset (change this!)
    cache: false,
  );

  // -----------------------------
  // AUTH SECTION
  // -----------------------------

  // Sign up with email
  Future<User?> signUp(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return result.user;
  }

  // Login
  Future<User?> login(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return result.user;
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Stream of auth state
  Stream<User?> get userStream => _auth.authStateChanges();

  // Get current user
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  // -----------------------------
  // FIRESTORE SECTION
  // -----------------------------

  // Add new document to a collection
  Future<String> addDoc(String collection, Map<String, dynamic> data) async {
    final doc = await _db.collection(collection).add(data);
    return doc.id;
  }

  // Set document with id
  Future<void> setDoc(
      String collection, String docId, Map<String, dynamic> data) async {
    await _db.collection(collection).doc(docId).set(data);
  }

  // Update document
  Future<void> updateDoc(
      String collection, String docId, Map<String, dynamic> data) async {
    await _db.collection(collection).doc(docId).update(data);
  }

  // Delete document
  Future<void> deleteDoc(String collection, String docId) async {
    await _db.collection(collection).doc(docId).delete();
  }

  // Read document by ID
  Future<Map<String, dynamic>?> getDoc(String collection, String docId) async {
    final doc = await _db.collection(collection).doc(docId).get();
    if (doc.exists) {
      return {"id": doc.id, ...doc.data() as Map<String, dynamic>};
    }
    return null;
  }

  // Read documents as Stream
  Stream<List<Map<String, dynamic>>> streamCollection(String collection) {
    return _db.collection(collection).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => {"id": doc.id, ...doc.data()})
          .toList();
    });
  }

  // Read once
  Future<List<Map<String, dynamic>>> getCollection(String collection) async {
    final snapshot = await _db.collection(collection).get();
    return snapshot.docs
        .map((doc) => {"id": doc.id, ...doc.data()})
        .toList();
  }

  // Query with where condition
  Future<List<Map<String, dynamic>>> queryCollection(
    String collection, 
    String field, 
    dynamic value
  ) async {
    final snapshot = await _db
        .collection(collection)
        .where(field, isEqualTo: value)
        .get();
    return snapshot.docs
        .map((doc) => {"id": doc.id, ...doc.data()})
        .toList();
  }

  // -----------------------------
  // CLOUDINARY STORAGE SECTION
  // -----------------------------

  // Upload file from File (for mobile)
  Future<String> uploadFile(File file, String folder) async {
    try {
      CloudinaryResponse response = await _cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          file.path,
          folder: folder,
          resourceType: CloudinaryResourceType.Image,
        ),
      );
      print('✅ File uploaded successfully');
      return response.secureUrl;
    } catch (e) {
      print('❌ Error uploading file: $e');
      throw Exception('Failed to upload file: $e');
    }
  }

  // Upload file from bytes (for web or general use)
  Future<String> uploadFileFromBytes(
    Uint8List bytes, 
    String fileName, 
    String folder
  ) async {
    try {
      CloudinaryResponse response = await _cloudinary.uploadFile(
        CloudinaryFile.fromBytesData(
          bytes,
          identifier: fileName,
          folder: folder,
          resourceType: CloudinaryResourceType.Image,
        ),
      );
      print('✅ File uploaded successfully');
      return response.secureUrl;
    } catch (e) {
      print('❌ Error uploading file: $e');
      throw Exception('Failed to upload file: $e');
    }
  }

  // Note: Cloudinary doesn't have a direct delete by URL method
  // You need to use the Admin API for deletion, which requires your API secret
  // For now, we'll just throw an exception
  Future<void> deleteFile(String publicId) async {
    // Cloudinary deletion requires API Key and Secret (server-side)
    // This method is not recommended for client-side apps
    throw UnimplementedError(
      'File deletion should be done server-side for security. '
      'Use Cloudinary Admin API with your API secret.'
    );
  }
}