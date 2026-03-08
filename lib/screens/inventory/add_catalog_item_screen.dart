import 'package:flutter/material.dart';
import '../../models/catalog_item.dart';
import '../../services/mock_db_service.dart';

class AddCatalogItemScreen extends StatefulWidget {
  final CatalogItem? itemToEdit;
  final bool isReadOnly;

  const AddCatalogItemScreen({super.key, this.itemToEdit, this.isReadOnly = false});

  @override
  State<AddCatalogItemScreen> createState() => _AddCatalogItemScreenState();
}

class _AddCatalogItemScreenState extends State<AddCatalogItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _taxRateCtrl = TextEditingController(text: '0.0');
  bool _isInventoryTracked = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.itemToEdit != null) {
      _nameCtrl.text = widget.itemToEdit!.name;
      _descCtrl.text = widget.itemToEdit!.description;
      _skuCtrl.text = widget.itemToEdit!.sku;
      _priceCtrl.text = widget.itemToEdit!.unitPrice.toString();
      _taxRateCtrl.text = widget.itemToEdit!.defaultTaxRate.toString();
      _isInventoryTracked = widget.itemToEdit!.isInventoryTracked;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _descCtrl.dispose(); _skuCtrl.dispose();
    _priceCtrl.dispose(); _taxRateCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _loading = true);

    try {
      final db = MockDbService();
      final item = CatalogItem(
        id: widget.itemToEdit?.id ?? 'item${DateTime.now().millisecondsSinceEpoch}',
        companyId: db.activeCompany!.id,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        sku: _skuCtrl.text.trim(),
        unitPrice: double.tryParse(_priceCtrl.text) ?? 0.0,
        defaultTaxRate: double.tryParse(_taxRateCtrl.text) ?? 0.0,
        isInventoryTracked: _isInventoryTracked,
      );

      if (widget.itemToEdit == null) {
        await db.addCatalogItem(item);
      } else {
        await db.addCatalogItem(item); // Overwrites in mock
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Product ${widget.itemToEdit == null ? 'added' : 'updated'} successfully.'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving product: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isReadOnly ? 'Product Details' : (widget.itemToEdit == null ? 'Add Product' : 'Edit Product')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(labelText: 'Product Name', border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _skuCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(labelText: 'SKU / Item Code', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: InputDecoration(
                        labelText: 'Unit Price',
                        border: const OutlineInputBorder(),
                        prefixText: '${MockDbService().activeCompany?.currencySymbol ?? '\$'} ',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _taxRateCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(labelText: 'Default Tax (%)', border: OutlineInputBorder(), suffixText: '%'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Track Inventory?'),
                subtitle: const Text('Enable to keep track of stock levels (coming soon).'),
                value: _isInventoryTracked,
                onChanged: widget.isReadOnly ? null : (v) => setState(() => _isInventoryTracked = v),
              ),
              const SizedBox(height: 32),
                if (!widget.isReadOnly)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _saveItem,
                    child: _loading 
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(widget.itemToEdit == null ? 'Save Product' : 'Update Product'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
