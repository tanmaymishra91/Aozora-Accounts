import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/mock_db_service.dart';

class ProfileAvatarWidget extends StatelessWidget {
  final VoidCallback onLogout;
  final VoidCallback onProfile;
  final VoidCallback onCompanySettings;

  const ProfileAvatarWidget({
    super.key,
    required this.onLogout,
    required this.onProfile,
    required this.onCompanySettings,
  });

  @override
  Widget build(BuildContext context) {
    final db = MockDbService();
    final staff = db.activeStaff;
    final initials = staff != null && staff.name.isNotEmpty
        ? staff.name.split(' ').map((n) => n[0]).take(2).join().toUpperCase()
        : '?';

    return PopupMenuButton<String>(
      tooltip: 'Account',
      onSelected: (value) {
        switch (value) {
          case 'profile': onProfile(); break;
          case 'company': onCompanySettings(); break;
          case 'help':
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Help & Support'),
                content: const Text('For help, please contact support@aozoradesu.com or visit our documentation.'),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
              ),
            );
            break;
          case 'logout': onLogout(); break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(staff?.name ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(staff?.role.toUpperCase() ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'profile', child: Row(children: [Icon(Icons.person_outline, size: 18), SizedBox(width: 8), Text('My Profile')])),
        if (MockDbService().isAdmin)
          const PopupMenuItem(value: 'company', child: Row(children: [Icon(Icons.business_outlined, size: 18), SizedBox(width: 8), Text('Company Settings')])),
        const PopupMenuItem(value: 'help', child: Row(children: [Icon(Icons.help_outline, size: 18), SizedBox(width: 8), Text('Help & Support')])),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'logout', child: Row(children: [Icon(Icons.logout, size: 18, color: Colors.red), SizedBox(width: 8), Text('Log Out', style: TextStyle(color: Colors.red))])),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: CircleAvatar(
          radius: 16,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: staff?.profilePicturePath != null
              ? ClipOval(
                  child: Image(
                    image: staff!.profilePicturePath!.startsWith('base64:')
                        ? MemoryImage(base64Decode(staff.profilePicturePath!.substring(7))) as ImageProvider
                        : (staff.profilePicturePath!.startsWith('assets/')
                            ? AssetImage(staff.profilePicturePath!)
                            : FileImage(File(staff.profilePicturePath!)) as ImageProvider),
                    fit: BoxFit.cover,
                    width: 32,
                    height: 32,
                  ),
                )
              : Text(initials, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimaryContainer)),
        ),
      ),
    );
  }
}
