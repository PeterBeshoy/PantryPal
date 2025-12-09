import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // ⚠️ Make sure these are correct from Cloudinary Dashboard
  final CloudinaryPublic _cloudinary = CloudinaryPublic(
    'dgkzb0qba',           // Your Cloud Name
    'pantryPal',     // Change this to your correct Upload Preset name
    cache: false,
  );

  /// Upload image to Cloudinary
  Future<String?> _uploadImageToCloudinary(File image) async {
    try {
      CloudinaryResponse response = await _cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          image.path,
          folder: 'profile_images',
          resourceType: CloudinaryResourceType.Image,
        ),
      );
      return response.secureUrl;
    } catch (e) {
      print('❌ Error uploading image: $e');
      return null;
    }
  }

  /// Signup with email & password
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? phone,
    double? weight,
    double? height,
    File? profileImage,
  }) async {
    try {
      // 1️⃣ Create user
      UserCredential userCred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      String? profileUrl;

      // 2️⃣ Upload profile image to Cloudinary if exists
      if (profileImage != null) {
        print('📤 Uploading image...');
        profileUrl = await _uploadImageToCloudinary(profileImage);
        if (profileUrl != null) {
          print('✅ Image uploaded successfully');
        }
      }

      // 3️⃣ Save user data in Firestore
      await _firestore.collection('users').doc(userCred.user!.uid).set({
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone ?? '',
        'weight': weight ?? 0.0,
        'height': height ?? 0.0,
        'profileImage': profileUrl ?? '',
        'password' :password ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Account created successfully');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw Exception('This email is already in use');
      } else if (e.code == 'weak-password') {
        throw Exception('Password is too weak (minimum 6 characters)');
      } else if (e.code == 'invalid-email') {
        throw Exception('Invalid email address');
      } else {
        throw Exception('Error: ${e.message}');
      }
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  /// Login
  Future<void> loginWithEmail(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('✅ Logged in successfully');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('No user found with this email');
      } else if (e.code == 'wrong-password') {
        throw Exception('Wrong password');
      } else if (e.code == 'invalid-email') {
        throw Exception('Invalid email address');
      } else {
        throw Exception('Error: ${e.message}');
      }
    }
  }

  /// Logout
  Future<void> logout() async {
    await _auth.signOut();
    print('✅ Logged out successfully');
  }

  /// Get current user
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  /// Get user data from Firestore
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('❌ Error fetching user data: $e');
      return null;
    }
  }

  /// Update user profile image
  Future<void> updateProfileImage(String uid, File newImage) async {
    try {
      String? newImageUrl = await _uploadImageToCloudinary(newImage);
      
      if (newImageUrl != null) {
        await _firestore.collection('users').doc(uid).update({
          'profileImage': newImageUrl,
        });
        print('✅ Profile image updated successfully');
      }
    } catch (e) {
      throw Exception('Failed to update profile image: $e');
    }
  }

  /// Update user info
  Future<void> updateUserInfo(String uid, {
    String? firstName,
    String? lastName,
    String? phone,
    double? weight,
    double? height,
  }) async {
    try {
      Map<String, dynamic> updates = {};
      if (firstName != null) updates['firstName'] = firstName;
      if (lastName != null) updates['lastName'] = lastName;
      if (phone != null) updates['phone'] = phone;
      if (weight != null) updates['weight'] = weight;
      if (height != null) updates['height'] = height;

      if (updates.isNotEmpty) {
        await _firestore.collection('users').doc(uid).update(updates);
        print('✅ User info updated successfully');
      }
    } catch (e) {
      throw Exception('Failed to update user info: $e');
    }
  }
}