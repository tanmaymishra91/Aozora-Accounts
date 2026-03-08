import 'package:flutter/material.dart';
import '../../models/journal_entry.dart';
import '../../services/mock_db_service.dart';
import 'add_journal_entry_screen.dart';

class JournalEntriesScreen extends StatefulWidget {
  const JournalEntriesScreen({super.key});

  @override
  State<JournalEntriesScreen> createState() => _JournalEntriesScreenState();
}

class _JournalEntriesScreenState extends State<JournalEntriesScreen> {
  final db = MockDbService();
  List<JournalEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  void _loadEntries() {
    if (db.activeCompany != null) {
      setState(() {
        _entries = db.getJournalEntriesForCompany(db.activeCompany!.id);
        // Sort by date descending
        _entries.sort((a, b) => b.date.compareTo(a.date));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal Entries'),
      ),
      body: Builder(builder: (context) {
        final currencySymbol = db.activeCompany?.currencySymbol ?? '\$';
        return _entries.isEmpty
          ? const Center(child: Text('No journal entries found.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _entries.length,
              itemBuilder: (context, index) {
                final entry = _entries[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: const Icon(Icons.history_edu),
                    title: Text(entry.description.isEmpty ? 'Journal Entry' : entry.description),
                    subtitle: Text(entry.date.toLocal().toString().split(' ')[0]),
                    trailing: PopupMenuButton<String>(
                      onSelected: (val) async {
                        if (val == 'edit') {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => AddJournalEntryScreen(journalEntryToEdit: entry)),
                          );
                          if (!mounted) return;
                          _loadEntries();
                        } else if (val == 'delete') {
                          if (!db.isAdmin) return;
                          final messenger = ScaffoldMessenger.of(context);
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete Entry?'),
                              content: const Text('Are you sure you want to delete this journal entry? This will reverse its effect on account balances.'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                              ],
                            ),
                          );
                          if (confirm == true) {
                             final error = await db.deleteJournalEntry(entry.id);
                             if (error == null) {
                               _loadEntries();
                               if (mounted) messenger.showSnackBar(const SnackBar(content: Text('Journal Entry deleted.')));
                             } else {
                               if (mounted) messenger.showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                             }
                          }
                        } else if (val == 'view') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => AddJournalEntryScreen(journalEntryToEdit: entry, isReadOnly: true)),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        if (db.isAdmin) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        if (db.isAdmin) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                        const PopupMenuItem(value: 'view', child: Text('View Details')),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        child: Column(
                          children: entry.lines.map((line) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(child: Text(line.accountName)),
                                SizedBox(
                                  width: 100,
                                  child: Text(line.debitCents > 0 ? '$currencySymbol${(line.debitCents / 100).toStringAsFixed(2)}' : '', textAlign: TextAlign.right, style: const TextStyle(color: Colors.green)),
                                ),
                                SizedBox(
                                  width: 100,
                                  child: Text(line.creditCents > 0 ? '$currencySymbol${(line.creditCents / 100).toStringAsFixed(2)}' : '', textAlign: TextAlign.right, style: const TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          )).toList(),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
      }),
      floatingActionButton: db.isAdmin ? FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddJournalEntryScreen()),
          );
          if (!mounted) return;
          if (result == true) _loadEntries();
        },
        child: const Icon(Icons.add),
      ) : null,
    );
  }
}
