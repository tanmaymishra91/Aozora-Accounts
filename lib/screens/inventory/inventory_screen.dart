import 'package:flutter/material.dart';
import '../../models/catalog_item.dart';
import '../../services/mock_db_service.dart';
import 'add_catalog_item_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final db = MockDbService();
  List<CatalogItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  void _loadItems() {
    if (db.activeCompany != null) {
      setState(() {
        _items = db.getCatalogItemsForCompany(db.activeCompany!.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product & Service Catalog'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inventory_2_outlined, size: 80, color: Theme.of(context).colorScheme.secondary.withAlpha(128)),
                  const SizedBox(height: 16),
                  Text('Catalog is empty. Add a product or service.', style: Theme.of(context).textTheme.headlineSmall),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                final currencySymbol = db.activeCompany?.currencySymbol ?? '\$';
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.shopping_bag)),
                    title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('SKU: ${item.sku.isEmpty ? 'N/A' : item.sku}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$currencySymbol${item.unitPrice.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueAccent),
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'edit') {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => AddCatalogItemScreen(itemToEdit: item)),
                              );
                              if (result == true) _loadItems();
                            } else if (value == 'delete') {
                              if (!db.isOwnerOrAdmin) return;
                              final messenger = ScaffoldMessenger.of(context);
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Delete Product?'),
                                  content: Text('Are you sure you want to delete "${item.name}"?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              );
                              if (confirm != true) return;
                              
                              final error = await db.deleteCatalogItem(item.id);
                              if (error == null) {
                                _loadItems();
                                messenger.showSnackBar(const SnackBar(content: Text('Product deleted.')));
                              } else {
                                messenger.showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                              }
                            } else if (value == 'view') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => AddCatalogItemScreen(itemToEdit: item, isReadOnly: true)),
                              );
                            }
                          },
                          itemBuilder: (context) => [
                            if (db.isAdmin) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                            if (db.isAdmin) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                            const PopupMenuItem(value: 'view', child: Text('View Details')),
                          ],
                        ),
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
                  MaterialPageRoute(builder: (_) => const AddCatalogItemScreen()),
                );
                if (result == true) _loadItems();
              },
              label: const Text('Add Product'),
              icon: const Icon(Icons.add_box),
            )
          : null,
    );
  }
}
