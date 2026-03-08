import 'package:flutter/material.dart';
import '../../services/mock_db_service.dart';
import '../../models/company.dart';
import '../../models/staff.dart';
import '../../main.dart';

class StaffLoginScreen extends StatefulWidget {
  final Company company;

  const StaffLoginScreen({super.key, required this.company});

  @override
  State<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends State<StaffLoginScreen> {
  final MockDbService _dbService = MockDbService();
  List<Staff> _staffList = [];

  @override
  void initState() {
    super.initState();
    _staffList = _dbService.getStaffForCompany(widget.company.id);
  }

  void _showPinDialog(Staff staff) {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text('Login as ${staff.name}'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Enter PIN Code',
              hintText: '(Try 1234, 0000, 1111)',
            ),
            obscureText: true,
            keyboardType: TextInputType.number,
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final success = await _dbService.verifyStaffPin(staff.id, controller.text);
                if (success) {
                  if (context.mounted) {
                    Navigator.pop(context); // close dialog
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const MainShell()),
                      (Route<dynamic> route) => false,
                    );
                  }
                } else {
                  if (context.mounted) {
                    Navigator.pop(context); // close dialog
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid PIN! Please try again.')));
                  }
                }
              },
              child: const Text('Login'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.company.name),
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 32),
              Text('Who is logging in?', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text('Select your staff profile'),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.builder(
                  itemCount: _staffList.length,
                  itemBuilder: (context, index) {
                    final staff = _staffList[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                          child: Text(staff.name[0].toUpperCase()),
                        ),
                        title: Text(staff.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Role: ${staff.role}'),
                        trailing: const Icon(Icons.login),
                        onTap: () => _showPinDialog(staff),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
