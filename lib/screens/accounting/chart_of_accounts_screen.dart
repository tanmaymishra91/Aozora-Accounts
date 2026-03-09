import 'package:flutter/material.dart';
import '../../models/account.dart';
import '../../services/mock_db_service.dart';
import 'add_journal_entry_screen.dart';
import 'journal_entries_screen.dart';

class ChartOfAccountsScreen extends StatefulWidget {
  const ChartOfAccountsScreen({super.key});

  @override
  State<ChartOfAccountsScreen> createState() => _ChartOfAccountsScreenState();
}

class _ChartOfAccountsScreenState extends State<ChartOfAccountsScreen> {
  final _db = MockDbService();

  @override
  Widget build(BuildContext context) {
    final companyId = _db.activeCompany?.id ?? '';
    final accounts = _db.getAccountsForCompany(companyId);

    // Group accounts by type
    Map<AccountType, List<Account>> grouped = {};
    for (var type in AccountType.values) {
      grouped[type] = accounts.where((a) => a.type == type).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chart of Accounts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const JournalEntriesScreen()),
            ).then((_) => setState(() {})),
            tooltip: 'View Journal Entries',
          ),
          if (_db.isAdmin) IconButton(
            icon: const Icon(Icons.history_edu),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddJournalEntryScreen()),
            ).then((_) => setState(() {})),
            tooltip: 'New Journal Entry',
          ),
          if (_db.isAdmin) IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddAccountDialog(),
            tooltip: 'Add Account',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: AccountType.values.map((type) {
          final typeAccounts = grouped[type] ?? [];
          if (typeAccounts.isEmpty) return const SizedBox.shrink();

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  tileColor: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
                  title: Text(
                    type.name.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ...typeAccounts.map((acc) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getColorForType(acc.type),
                    child: Text(acc.code.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                  title: Text(acc.name),
                  subtitle: Text('Code: ${acc.code}'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        _showAddAccountDialog(accountToEdit: acc);
                      } else if (value == 'delete') {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete Account?'),
                            content: Text('Are you sure you want to delete "${acc.name}"? This may affect ledger balances.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await _db.deleteAccount(acc.id);
                          if (mounted) setState(() {});
                        }
                      } else if (value == 'view') {
                        _showAddAccountDialog(accountToEdit: acc, isReadOnly: true);
                      }
                    },
                    itemBuilder: (context) => [
                      if (_db.isAdmin) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      if (_db.isAdmin) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                      const PopupMenuItem(value: 'view', child: Text('View Details')),
                    ],
                  ),
                )),
              ],
            ),
          );
        }).toList(),
      ),
      floatingActionButton: _db.isAdmin
          ? FloatingActionButton(
              onPressed: () => _showAddAccountDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Color _getColorForType(AccountType type) {
    switch (type) {
      case AccountType.asset: return Colors.green;
      case AccountType.liability: return Colors.red;
      case AccountType.equity: return Colors.blue;
      case AccountType.revenue: return Colors.amber;
      case AccountType.expense: return Colors.orange;
    }
  }

  void _showAddAccountDialog({Account? accountToEdit, bool isReadOnly = false}) {
    final nameController = TextEditingController(text: accountToEdit?.name ?? '');
    final codeController = TextEditingController(text: accountToEdit?.code ?? '');
    AccountType selectedType = accountToEdit?.type ?? AccountType.asset;

    showDialog(
      context: context,
      builder: (context) {
        bool localLoading = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(accountToEdit == null ? 'Add New Account' : 'Edit Account'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (localLoading)
                  const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()))
                else ...[
                  TextField(
                    controller: nameController,
                    readOnly: isReadOnly,
                    decoration: const InputDecoration(labelText: 'Account Name (e.g., Petty Cash)'),
                  ),
                  TextField(
                    controller: codeController,
                    readOnly: isReadOnly,
                    decoration: const InputDecoration(labelText: 'Account Code (e.g., 1020)'),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<AccountType>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: AccountType.values.map((type) => DropdownMenuItem(
                      value: type,
                      child: Text(type.name.toUpperCase()),
                    )).toList(),
                    onChanged: isReadOnly ? null : (val) => setDialogState(() => selectedType = val!),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(isReadOnly ? 'Close' : 'Cancel'),
              ),
              if (!isReadOnly) ElevatedButton(
                onPressed: localLoading ? null : () async {
                  if (nameController.text.isNotEmpty && codeController.text.isNotEmpty) {
                    setDialogState(() => localLoading = true);
                    try {
                      final newAcc = Account(
                        id: accountToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                        code: codeController.text,
                        name: nameController.text,
                        type: selectedType,
                        companyId: _db.activeCompany?.id ?? '',
                      );
                      await _db.addAccount(newAcc); // Overwrites in mock if ID exists
                      if (context.mounted) {
                        Navigator.pop(context);
                        setState(() {}); // Refresh screen
                      }
                    } catch (e) {
                      if (context.mounted) {
                        setDialogState(() => localLoading = false);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving account: $e'), backgroundColor: Colors.red));
                      }
                    }
                  }
                },
                child: Text(accountToEdit == null ? 'Create' : 'Update'),
              ),
            ],
          );
        },
      );
    },
  );
}
}
