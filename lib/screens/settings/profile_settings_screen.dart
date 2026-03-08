import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'dart:io';
import '../../services/mock_db_service.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});
  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> with SingleTickerProviderStateMixin {
  final db = MockDbService();
  late TabController _tabs;

  // General fields
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _dobCtrl;
  late TextEditingController _timezoneCtrl;
  String? _profilePicturePath;

  // Security fields
  final _oldPinCtrl = TextEditingController();
  final _newPinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    final s = db.activeStaff;
    _nameCtrl = TextEditingController(text: s?.name ?? '');
    _phoneCtrl = TextEditingController(text: s?.phone ?? '');
    _dobCtrl = TextEditingController(text: s?.dob ?? '');
    _timezoneCtrl = TextEditingController(text: s?.timezone ?? 'UTC+05:30');
    _profilePicturePath = s?.profilePicturePath;
  }

  @override
  void dispose() {
    _tabs.dispose();
    _nameCtrl.dispose(); _phoneCtrl.dispose();
    _dobCtrl.dispose(); _timezoneCtrl.dispose();
    _oldPinCtrl.dispose(); _newPinCtrl.dispose(); _confirmPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    await db.updateStaffProfile(
      db.activeStaff!.id,
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      dob: _dobCtrl.text.trim(),
      timezone: _timezoneCtrl.text.trim(),
      profilePicturePath: _profilePicturePath,
    );
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Profile updated successfully!'), backgroundColor: Colors.green));
    }
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'svg', 'ico', 'gif', 'webp', 'bmp'],
        withData: true,
      );
      if (result != null && result.files.single.bytes != null) {
        final b64 = base64Encode(result.files.single.bytes!);
        setState(() => _profilePicturePath = 'base64:$b64');
      } else if (result != null && result.files.single.path != null) {
        setState(() => _profilePicturePath = result.files.single.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
      }
    }
  }

  Future<void> _changePin() async {
    if (_newPinCtrl.text.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN must be at least 4 digits.'), backgroundColor: Colors.red));
      return;
    }
    if (_newPinCtrl.text != _confirmPinCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New PINs do not match.'), backgroundColor: Colors.red));
      return;
    }
    final error = await db.changePin(db.activeStaff!.id, _oldPinCtrl.text, _newPinCtrl.text);
    if (mounted) {
      if (error == null) {
        _oldPinCtrl.clear(); _newPinCtrl.clear(); _confirmPinCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ PIN changed successfully!'), backgroundColor: Colors.green));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final staff = db.activeStaff;
    if (staff == null) return const Scaffold(body: Center(child: Text('No active session.')));

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        bottom: TabBar(controller: _tabs, tabs: const [Tab(text: 'General'), Tab(text: 'Security')]),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          // --- GENERAL TAB ---
          ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Avatar area
              Center(
                child: Stack(
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: CircleAvatar(
                        radius: 44,
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        backgroundImage: _profilePicturePath != null 
                          ? (_profilePicturePath!.startsWith('base64:') 
                              ? MemoryImage(base64Decode(_profilePicturePath!.substring(7))) as ImageProvider
                              : (_profilePicturePath!.startsWith('assets/') ? AssetImage(_profilePicturePath!) : FileImage(File(_profilePicturePath!)) as ImageProvider))
                          : null,
                        child: _profilePicturePath == null ? Text(
                          staff.name.split(' ').map((n) => n[0]).take(2).join().toUpperCase(),
                          style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimaryContainer),
                        ) : null,
                      ),
                    ),
                    Positioned(
                      bottom: 0, right: 0,
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Center(child: Text(staff.role.toUpperCase(), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold))),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person))),
                      const SizedBox(height: 16),
                      TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone)), keyboardType: TextInputType.phone),
                      const SizedBox(height: 16),
                      TextField(controller: _dobCtrl, decoration: const InputDecoration(labelText: 'Date of Birth', prefixIcon: Icon(Icons.calendar_today)), readOnly: true,
                        onTap: () async {
                          final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(1940), lastDate: DateTime.now());
                          if (d != null) _dobCtrl.text = '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
                        }),
                      const SizedBox(height: 16),
                      TextField(controller: _timezoneCtrl, decoration: const InputDecoration(labelText: 'Timezone', prefixIcon: Icon(Icons.schedule))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.save), label: const Text('Save Changes'), onPressed: _saveProfile)),
            ],
          ),

          // --- SECURITY TAB ---
          ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Change PIN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 16),
                      TextField(controller: _oldPinCtrl, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Current PIN', prefixIcon: Icon(Icons.lock))),
                      const SizedBox(height: 12),
                      TextField(controller: _newPinCtrl, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'New PIN', prefixIcon: Icon(Icons.lock_outline))),
                      const SizedBox(height: 12),
                      TextField(controller: _confirmPinCtrl, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Confirm New PIN', prefixIcon: Icon(Icons.lock_reset))),
                      const SizedBox(height: 16),
                      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _changePin, child: const Text('Update PIN'))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
