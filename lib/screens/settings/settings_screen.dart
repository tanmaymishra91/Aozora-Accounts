import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import '../../services/backup_service.dart';
import '../../services/google_drive_service.dart';
import '../../main.dart';
import '../../services/mock_db_service.dart';
import '../company/staff_management_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final MockDbService _dbService = MockDbService();
  final GoogleDriveService _googleDrive = GoogleDriveService();
  bool _isSyncing = false;

  Future<void> _downloadBackup() async {
    try {
      await BackupService.downloadBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Backup process complete!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _importBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final bytes = result.files.first.bytes;
      if (bytes == null) return;
      final jsonStr = utf8.decode(bytes);
      final error = await BackupService.importBackup(jsonStr);
      if (mounted) {
        if (error == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Backup imported! Restarting...'), backgroundColor: Colors.green),
          );
          await Future.delayed(const Duration(seconds: 1));
          if (mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainShell()),
              (_) => false,
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _backupToCloud() async {
    setState(() => _isSyncing = true);
    final result = await _googleDrive.backupToDrive();
    if (mounted) {
      setState(() => _isSyncing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result),
          backgroundColor: result.contains('Error') ? Colors.red : Colors.green,
        ),
      );
    }
  }

  Future<void> _restoreFromCloud() async {
    setState(() => _isSyncing = true);
    final result = await _googleDrive.restoreFromDrive();
    if (mounted) {
      setState(() => _isSyncing = false);
      if (result.contains('Successfully')) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Restore Complete'),
            content: const Text('Data restored from Google Drive. The app will restart to apply changes.'),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const MainShell()), // Simple restart
                  (route) => false,
                ),
                child: const Text('Restart Now'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- Session Info ---
          ListTile(
            leading: const Icon(Icons.business, color: Colors.blue),
            title: const Text('Active Company'),
            subtitle: Text(_dbService.activeCompany?.name ?? 'None'),
          ),
          ListTile(
            leading: const Icon(Icons.person, color: Colors.green),
            title: const Text('Active Staff'),
            subtitle: Text(_dbService.activeStaff?.name ?? 'None'),
          ),
          if (_dbService.isAdmin) ...[
            const Divider(height: 32),
            Text('Security & Team', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.group_add, color: Colors.purple),
                title: const Text('Manage Team'),
                subtitle: const Text('Add/Remove staff and manage roles'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StaffManagementScreen())),
              ),
            ),
          ],
          const Divider(height: 32),

          // --- Backup Section ---
          Text('Backup & Restore', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          // Manual Backup
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.download_for_offline, size: 28),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Download Backup', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('Exports all your accounting data as a JSON file', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13)),
                    ])),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.download),
                      label: const Text('Download Backup (.json)'),
                      onPressed: _downloadBackup,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Manual Import
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.upload_file, size: 28),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Import Backup', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('Restore from a previously downloaded .json backup file', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13)),
                    ])),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.upload),
                      label: const Text('Import from File (.json)'),
                      onPressed: _importBackup,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // --- Google Drive Sync ---
          Text('Cloud Sync', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.cloud_sync, size: 28, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Google Drive Sync', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('Auto-sync & backup to your personal Google Drive', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13)),
                    ])),
                    if (_isSyncing) const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.cloud_upload),
                      label: const Text('Backup to Google Drive'),
                      onPressed: _isSyncing ? null : _backupToCloud,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.cloud_download),
                      label: const Text('Restore from Google Drive'),
                      onPressed: _isSyncing ? null : _restoreFromCloud,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),
          // --- Theme Section ---
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: themeNotifier,
                  builder: (context, mode, child) {
                    return Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.dark_mode),
                          title: const Text('Dark Theme'),
                          onTap: () => themeNotifier.value = ThemeMode.dark,
                          trailing: mode == ThemeMode.dark ? const Icon(Icons.check_circle, color: Colors.blue) : null,
                        ),
                        ListTile(
                          leading: const Icon(Icons.light_mode),
                          title: const Text('Light Theme'),
                          onTap: () => themeNotifier.value = ThemeMode.light,
                          trailing: mode == ThemeMode.light ? const Icon(Icons.check_circle, color: Colors.blue) : null,
                        ),
                        ListTile(
                          leading: const Icon(Icons.brightness_auto),
                          title: const Text('System Default'),
                          onTap: () => themeNotifier.value = ThemeMode.system,
                          trailing: mode == ThemeMode.system ? const Icon(Icons.check_circle, color: Colors.blue) : null,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
