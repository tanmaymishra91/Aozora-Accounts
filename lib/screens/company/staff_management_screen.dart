import 'package:flutter/material.dart';
import '../../models/staff.dart';
import '../../services/mock_db_service.dart';

class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  final db = MockDbService();
  List<Staff> _staff = [];

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  void _loadStaff() {
    if (db.activeCompany != null) {
      setState(() {
        _staff = db.getStaffForCompany(db.activeCompany!.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Management'),
        actions: [
          if (db.isAdmin)
            IconButton(
              icon: const Icon(Icons.person_add),
              onPressed: _showAddStaffDialog,
              tooltip: 'Add Staff Member',
            ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _staff.length,
        itemBuilder: (context, index) {
          final person = _staff[index];
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(person.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Role: ${person.role}'),
              trailing: db.isAdmin && person.id != db.activeStaff?.id
                  ? IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () async {
                        final error = await db.deleteStaff(person.id);
                        if (error == null) {
                          _loadStaff();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Staff member removed.')));
                          }
                        } else {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                          }
                        }
                      },
                    )
                  : null,
            ),
          );
        },
      ),
      floatingActionButton: db.isAdmin ? FloatingActionButton.extended(
        onPressed: _showAddStaffDialog,
        icon: const Icon(Icons.add),
        label: const Text('New Staff'),
      ) : null,
    );
  }

  void _showAddStaffDialog() {
    final nameCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    final adminPinCtrl = TextEditingController();
    String selectedRole = 'Staff';

    showDialog(
      context: context,
      builder: (context) {
        bool localLoading = false;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
              title: const Text('Add Staff Member'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (localLoading)
                      const SizedBox(
                        height: 100,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      const Text('Authorized Admin PIN required.', style: TextStyle(color: Colors.red, fontSize: 12)),
                      TextField(
                        controller: adminPinCtrl,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'YOUR Admin PIN'),
                      ),
                      const Divider(height: 32),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(labelText: 'Staff Name'),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: ['Staff', 'Manager', 'Admin'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                        onChanged: (val) => setDialogState(() => selectedRole = val!),
                      ),
                      TextField(
                        controller: pinCtrl,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'New Staff PIN'),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: localLoading ? null : () async {
                    if (db.verifyPin(adminPinCtrl.text)) {
                      setDialogState(() => localLoading = true);
                      try {
                        final newStaff = Staff(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          companyId: db.activeCompany!.id,
                          name: nameCtrl.text,
                          role: selectedRole,
                          pin: pinCtrl.text,
                        );
                        await db.addStaff(newStaff, adminPinCtrl.text);
                        if (context.mounted) {
                          Navigator.pop(context);
                          _loadStaff();
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Staff member added!')));
                        }
                      } catch (e) {
                        if (context.mounted) {
                          setDialogState(() => localLoading = false);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error adding staff: $e'), backgroundColor: Colors.red));
                        }
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid Admin PIN'), backgroundColor: Colors.red));
                    }
                  },
                  child: const Text('Add Staff'),
                ),
              ],
            ),
        );
      },
    );
  }
}
