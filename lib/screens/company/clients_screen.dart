import 'package:flutter/material.dart';
import '../../models/client.dart';
import '../../services/mock_db_service.dart';
import 'add_client_screen.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final db = MockDbService();
  List<Client> _clients = [];

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  void _loadClients() {
    if (db.activeCompany != null) {
      setState(() {
        _clients = db.getClientsForCompany(db.activeCompany!.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Client Directory'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _clients.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 80, color: Theme.of(context).colorScheme.primary.withAlpha(128)),
                  const SizedBox(height: 16),
                  Text('No clients found. Add your first client!', style: Theme.of(context).textTheme.headlineSmall),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _clients.length,
              itemBuilder: (context, index) {
                final client = _clients[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                      child: Text(client.businessName[0].toUpperCase(), style: TextStyle(color: Theme.of(context).colorScheme.onSecondaryContainer)),
                    ),
                    title: Text(client.businessName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${client.primaryContactName} • ${client.email}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'edit') {
                           final result = await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => AddClientScreen(clientToEdit: client)),
                           );
                           if (result == true) _loadClients();
                        } else if (value == 'delete') {
                          if (!db.isOwnerOrAdmin) return;
                          final messenger = ScaffoldMessenger.of(context);
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete Client?'),
                              content: Text('Are you sure you want to delete "${client.businessName}"?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                              ],
                            ),
                          );
                          if (confirm != true) return;
                          
                          final error = await db.deleteClient(client.id);
                          if (error == null) {
                            _loadClients();
                            messenger.showSnackBar(const SnackBar(content: Text('Client deleted.')));
                          } else {
                            messenger.showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                          }
                        } else if (value == 'view') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => AddClientScreen(clientToEdit: client, isReadOnly: true)),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        if (db.isAdmin) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        if (db.isAdmin) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                        const PopupMenuItem(value: 'view', child: Text('View Details')),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: db.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddClientScreen()),
                );
                if (result == true) _loadClients();
              },
              label: const Text('Add Client'),
              icon: const Icon(Icons.person_add),
            )
          : null,
    );
  }
}
