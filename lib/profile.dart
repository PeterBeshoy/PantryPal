import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final User? user = FirebaseAuth.instance.currentUser;
  bool _uploadingImage = false;
  String? _photoUrl;
  File? _selectedImage;
  bool _isPremiumUser = false;
  String _firstName = '';

  List<String> _dietaryPrefs = [];
  List<String> _allergies = [];

  @override
  void initState() {
    super.initState();
    _photoUrl = user?.photoURL;
    _loadFirestoreProfileIfNeeded();
  }

  Future<void> _loadFirestoreProfileIfNeeded() async {
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        
        // Load photo URL from Firestore - استخدم profileImage بدل photoUrl
        String? firestorePhotoUrl = data['profileImage'] ?? data['photoUrl'];
        if (firestorePhotoUrl != null && firestorePhotoUrl.isNotEmpty) {
          if (user!.photoURL == null || user!.photoURL!.isEmpty || user!.photoURL != firestorePhotoUrl) {
            await user!.updatePhotoURL(firestorePhotoUrl);
          }
          _photoUrl = firestorePhotoUrl;
        } else {
          _photoUrl = user!.photoURL;
        }
        
        // Load first name
        String firstName = data['firstName'] ?? '';
        if (firstName.isEmpty) {
          String fullName = data['name'] ?? user!.displayName ?? '';
          firstName = fullName.split(' ').first;
        }
        _firstName = firstName;
        
        setState(() {
          _isPremiumUser = data['isPremium'] == true;
          _dietaryPrefs = List<String>.from(data['dietaryPrefs'] ?? []);
          _allergies = List<String>.from(data['allergies'] ?? []);
        });
      } else {
        setState(() {
          _photoUrl = user!.photoURL;
          _firstName = (user!.displayName ?? '').split(' ').first;
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;
      setState(() => _selectedImage = File(picked.path));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Image pick failed: $e')));
      }
    }
  }

  void _cancelPreview() => setState(() => _selectedImage = null);

  Future<void> _uploadImage() async {
    if (user == null || _selectedImage == null || !_selectedImage!.existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No image selected or file not found')),
        );
      }
      return;
    }
    setState(() => _uploadingImage = true);
    try {
      final storageRef =
          FirebaseStorage.instance.ref().child('users/${user!.uid}/profile.jpg');
      final snapshot = await storageRef.putFile(_selectedImage!);
      final downloadUrl = await snapshot.ref.getDownloadURL();

      await user!.updatePhotoURL(downloadUrl);
      await FirebaseFirestore.instance.collection('users').doc(user!.uid).set({
        'profileImage': downloadUrl,  // غيرها من photoUrl لـ profileImage
        'photoUrl': downloadUrl,      // خليها موجودة للتوافق
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      setState(() {
        _photoUrl = downloadUrl;
        _selectedImage = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const PantryPalApp()),
    );
  }

  void _openDataManagement() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DataManagementSheet(
        uid: user!.uid,
        currentName: user!.displayName ?? '',
        currentPhone: '',
        currentAddress: '',
        dietaryPrefs: _dietaryPrefs,
        allergies: _allergies,
        onProfileUpdated: (name, phone, address, diets, allergies) {
          setState(() {
            _dietaryPrefs = diets;
            _allergies = allergies;
            _firstName = name.split(' ').first;
            if (name.isNotEmpty) user!.updateDisplayName(name);
          });
        },
      ),
    );
  }

  Future<void> _callNumber(String number) async {
    final Uri uri = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot launch phone app')),
      );
    }
  }

  Future<void> _addPreferenceDialog({
    required String title,
    required List<String> list,
    required String field,
  }) async {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Add $title'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: 'Enter $title'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              list.add(controller.text.trim());
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user!.uid)
                  .set({field: list}, SetOptions(merge: true));
              setState(() {});
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayImage = _selectedImage != null
        ? FileImage(_selectedImage!)
        : (_photoUrl != null ? NetworkImage(_photoUrl!) : null);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8FA),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text("Profile",
            style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 8),
            Stack(
              children: [
                CircleAvatar(
                  radius: 55,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: displayImage as ImageProvider<Object>?,
                  child: displayImage == null
                      ? const Icon(Icons.person, size: 50, color: Colors.grey)
                      : null,
                ),
                if (_uploadingImage)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  right: 4,
                  child: Row(
                    children: [
                      InkWell(
                        onTap: _pickImage,
                        child: const CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.green,
                          child: Icon(Icons.camera_alt, size: 18, color: Colors.white),
                        ),
                      ),
                      if (_selectedImage != null) ...[
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: _cancelPreview,
                          child: const CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.red,
                            child: Icon(Icons.close, size: 18, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: _uploadImage,
                          child: const CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.blue,
                            child: Icon(Icons.upload, size: 18, color: Colors.white),
                          ),
                        ),
                      ]
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_firstName.isEmpty ? 'No Name' : _firstName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(width: 6),
                if (_isPremiumUser)
                  const Icon(Icons.star, color: Colors.amber, size: 20),
              ],
            ),
            const SizedBox(height: 4),
            Text(user?.email ?? 'No email', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),

            // Preferences
            const SectionTitle(title: "Preferences"),
            SettingTile(
              icon: Icons.restaurant_menu,
              title: "Dietary Preferences",
              subtitle: _dietaryPrefs.join(", "),
              onTap: () => _addPreferenceDialog(
                  title: "Dietary Preference", list: _dietaryPrefs, field: "dietaryPrefs"),
            ),
            SettingTile(
              icon: Icons.no_food_outlined,
              title: "Allergies & Restrictions",
              subtitle: _allergies.join(", "),
              onTap: () => _addPreferenceDialog(
                  title: "Allergy/Restriction", list: _allergies, field: "allergies"),
            ),
            const SizedBox(height: 24),

            // Settings
            const SectionTitle(title: "Settings"),
            const ToggleSettingTile(
              icon: Icons.notifications_active_outlined,
              title: "Expiration Alerts",
              subtitle: "Notify 3 days before expiration",
            ),
            SettingTile(
              icon: Icons.storage_rounded,
              title: "Data Management",
              subtitle: "Edit your name, phone, address & preferences",
              onTap: _openDataManagement,
            ),
            const SizedBox(height: 24),

            // Support
            const SectionTitle(title: "Support"),
            SettingTile(
              icon: Icons.support_agent,
              title: "Contact Support",
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Row(
                      children: const [
                        Icon(Icons.support_agent, color: Colors.green),
                        SizedBox(width: 8),
                        Text("Technical Support")
                      ],
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Need help? Our support team is ready to assist you."),
                        const SizedBox(height: 12),
                        const Text("Technical support numbers:"),
                        const SizedBox(height: 8),
                        ...[
                          "01286354482",
                          "01285375233",
                          "01205118179",
                          "01226346504",
                          "01222514022",
                          "01100677775"
                        ].map((number) => InkWell(
                              onTap: () => _callNumber(number),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                child: Text(number,
                                    style: const TextStyle(
                                        color: Colors.blue,
                                        decoration: TextDecoration.underline)),
                              ),
                            )),
                        const SizedBox(height: 12),
                        const Text("We aim to respond as quickly as possible. Thank you for using our app!"),
                      ],
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK")),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            OutlinedButton(onPressed: _signOut, child: const Text('Sign out')),
          ],
        ),
      ),
    );
  }
}

// ---------- Components ----------
class SectionTitle extends StatelessWidget {
  final String title;
  const SectionTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title,
            style: const TextStyle(
                color: Colors.grey, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  const SettingTile(
      {super.key,
      required this.icon,
      required this.title,
      this.subtitle,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2))
        ],
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.green),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle != null
            ? Text(subtitle!, style: const TextStyle(color: Colors.grey))
            : null,
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

class ToggleSettingTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const ToggleSettingTile(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle});

  @override
  State<ToggleSettingTile> createState() => _ToggleSettingTileState();
}

class _ToggleSettingTileState extends State<ToggleSettingTile> {
  bool _isToggled = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2))
        ],
      ),
      child: ListTile(
        leading: Icon(widget.icon, color: Colors.green),
        title: Text(widget.title,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle:
            Text(widget.subtitle, style: const TextStyle(color: Colors.grey)),
        trailing: Switch(
          value: _isToggled,
          activeThumbColor: Colors.green,
          onChanged: (val) => setState(() => _isToggled = val),
        ),
      ),
    );
  }
}

// ---------- Data Management Sheet ----------
class DataManagementSheet extends StatefulWidget {
  final String uid;
  final String currentName;
  final String currentPhone;
  final String currentAddress;
  final List<String> dietaryPrefs;
  final List<String> allergies;
  final Function(String name, String phone, String address, List<String> diets,
      List<String> allergies)? onProfileUpdated;

  const DataManagementSheet({
    super.key,
    required this.uid,
    required this.currentName,
    required this.currentPhone,
    required this.currentAddress,
    required this.dietaryPrefs,
    required this.allergies,
    this.onProfileUpdated,
  });

  @override
  State<DataManagementSheet> createState() => _DataManagementSheetState();
}

class _DataManagementSheetState extends State<DataManagementSheet> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late List<String> _dietaryPrefs;
  late List<String> _allergies;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _phoneController = TextEditingController(text: widget.currentPhone);
    _addressController = TextEditingController(text: widget.currentAddress);
    _dietaryPrefs = List.from(widget.dietaryPrefs);
    _allergies = List.from(widget.allergies);
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final doc = await _firestore.collection('users').doc(widget.uid).get();
    if (doc.exists) {
      final data = doc.data()!;
      _nameController.text = data['name'] ?? _nameController.text;
      _phoneController.text = data['phone'] ?? _phoneController.text;
      _addressController.text = data['address'] ?? _addressController.text;
      _dietaryPrefs = List<String>.from(data['dietaryPrefs'] ?? _dietaryPrefs);
      _allergies = List<String>.from(data['allergies'] ?? _allergies);
      setState(() {});
    }
  }

  Future<void> _saveData() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    await _firestore.collection('users').doc(widget.uid).set({
      'name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'dietaryPrefs': _dietaryPrefs,
      'allergies': _allergies,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (widget.onProfileUpdated != null) {
      widget.onProfileUpdated!(
        _nameController.text.trim(),
        _phoneController.text.trim(),
        _addressController.text.trim(),
        _dietaryPrefs,
        _allergies,
      );
    }

    await FirebaseAuth.instance.currentUser
        ?.updateDisplayName(_nameController.text.trim());

    setState(() => _isLoading = false);
    Navigator.pop(context);
  }

  Future<void> _addPreference(
      String title, List<String> list, String field) async {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Add $title'),
        content: TextField(
            controller: controller,
            decoration: InputDecoration(hintText: 'Enter $title')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () async {
                if (controller.text.trim().isEmpty) return;
                list.add(controller.text.trim());
                await _firestore
                    .collection('users')
                    .doc(widget.uid)
                    .set({field: list}, SetOptions(merge: true));
                setState(() {});
                Navigator.pop(context);
              },
              child: const Text('Add')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          top: 16,
          left: 16,
          right: 16),
      child: SingleChildScrollView(
        child: Column(
          children: [
            const Text("Data Management",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Name')),
                  TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(labelText: 'Phone')),
                  TextFormField(
                      controller: _addressController,
                      decoration: const InputDecoration(labelText: 'Address')),
                  const SizedBox(height: 12),
                  SectionTitle(title: "Dietary Preferences"),
                  Wrap(
                    spacing: 6,
                    children: [
                      ..._dietaryPrefs
                          .map((e) => Chip(
                                label: Text(e),
                                onDeleted: () {
                                  setState(() => _dietaryPrefs.remove(e));
                                },
                              ))
                          .toList(),
                      ActionChip(
                        label: const Icon(Icons.add),
                        onPressed: () => _addPreference("Dietary Preference",
                            _dietaryPrefs, "dietaryPrefs"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SectionTitle(title: "Allergies"),
                  Wrap(
                    spacing: 6,
                    children: [
                      ..._allergies
                          .map((e) => Chip(
                                label: Text(e),
                                onDeleted: () {
                                  setState(() => _allergies.remove(e));
                                },
                              ))
                          .toList(),
                      ActionChip(
                        label: const Icon(Icons.add),
                        onPressed: () => _addPreference(
                            "Allergy/Restriction", _allergies, "allergies"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                      onPressed: _saveData,
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Save')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}