import 'package:flutter/material.dart';
import '../../models/invoice.dart';
import '../../models/client.dart';
import '../../services/mock_db_service.dart';
import '../../models/catalog_item.dart';

class AddInvoiceScreen extends StatefulWidget {
  final Invoice? invoice;
  const AddInvoiceScreen({super.key, this.invoice});

  @override
  State<AddInvoiceScreen> createState() => _AddInvoiceScreenState();
}

/// Helper class to manage controllers for a single line item
class _ItemControllers {
  final TextEditingController name;
  final TextEditingController description;
  final TextEditingController qty;
  final TextEditingController rate;
  final TextEditingController taxRate;

  _ItemControllers({
    required String nameText,
    required String descText,
    required double qtyVal,
    required double rateVal,
    required double taxRateVal,
  })  : name = TextEditingController(text: nameText),
        description = TextEditingController(text: descText),
        qty = TextEditingController(text: qtyVal.toString()),
        rate = TextEditingController(text: rateVal.toString()),
        taxRate = TextEditingController(text: taxRateVal.toString());

  void dispose() {
    name.dispose();
    description.dispose();
    qty.dispose();
    rate.dispose();
    taxRate.dispose();
  }
}

class _AddInvoiceScreenState extends State<AddInvoiceScreen> {
  final _descriptionController = TextEditingController();
  final _termsController = TextEditingController(text: 'Due on Receipt');
  bool _loading = false;

  
  Client? _selectedClient;
  
  DateTime _selectedDate = DateTime.now();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  
  List<InvoiceItem> _items = [];
  List<_ItemControllers> _itemControllers = [];

  @override
  void initState() {
    super.initState();
    if (widget.invoice != null) {
      final inv = widget.invoice!;
      
      // Look up existing client if editing
      final db = MockDbService();
      if (db.activeCompany != null) {
         try {
           _selectedClient = db.getClientsForCompany(db.activeCompany!.id).firstWhere(
             (c) => c.businessName == inv.customerName
           );
         } catch (_) {}
      }

      _descriptionController.text = inv.description;
      _selectedDate = DateTime.tryParse(inv.date) ?? DateTime.now();
      _termsController.text = inv.terms ?? 'Due on Receipt';

      _dueDate = inv.dueDate != null ? DateTime.tryParse(inv.dueDate!) ?? DateTime.now().add(const Duration(days: 7)) : DateTime.now().add(const Duration(days: 7));
      
      _items = List.from(inv.items);
    }
    if (_items.isEmpty) {
      _items.add(InvoiceItem(name: '', description: '', qty: 1, rate: 0.0, taxRate: 0.0));
    }

    // Initialize controllers
    _itemControllers = _items.map((item) => _ItemControllers(
      nameText: item.name,
      descText: item.description,
      qtyVal: item.qty,
      rateVal: item.rate,
      taxRateVal: item.taxRate,
    )).toList();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _termsController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectDueDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _dueDate) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  void _addItem() {
    setState(() {
      final newItem = InvoiceItem(name: '', description: '', qty: 1, rate: 0.0, taxRate: 0.0);
      _items.add(newItem);
      _itemControllers.add(_ItemControllers(
        nameText: newItem.name,
        descText: newItem.description,
        qtyVal: newItem.qty,
        rateVal: newItem.rate,
        taxRateVal: newItem.taxRate,
      ));
    });
  }

  void _removeItem(int index) {
    if (_items.length > 1) {
      setState(() {
        _items.removeAt(index);
        _itemControllers[index].dispose();
        _itemControllers.removeAt(index);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('At least one item is required.')));
    }
  }

  void _updateItem(int index, {String? name, String? sku, String? desc, double? qty, double? rate, double? taxRate}) {
    final current = _items[index];
    final controllers = _itemControllers[index];
    setState(() {
      _items[index] = InvoiceItem(
        name: name ?? current.name,
        sku: sku ?? current.sku,
        description: desc ?? current.description,
        qty: qty ?? current.qty,
        rate: rate ?? current.rate,
        taxRate: taxRate ?? current.taxRate,
      );

      // Sync controllers for auto-population
      if (name != null && controllers.name.text != name) controllers.name.text = name;
      if (desc != null && controllers.description.text != desc) controllers.description.text = desc;
      if (qty != null && controllers.qty.text != qty.toString()) controllers.qty.text = qty.toString();
      if (rate != null && controllers.rate.text != rate.toString()) controllers.rate.text = rate.toString();
      if (taxRate != null && controllers.taxRate.text != taxRate.toString()) controllers.taxRate.text = taxRate.toString();
    });
  }

  double get _subTotal => _items.fold(0, (sum, item) => sum + item.amount);
  double get _taxAmount => _items.fold(0, (sum, item) => sum + (item.amount * item.taxRate / 100));
  double get _totalAmount => _subTotal + _taxAmount;

  Future<void> _submitInvoice() async {
    if (_selectedClient == null || _items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a client and add at least one item.')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final db = MockDbService();
      if (db.activeCompany == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No active company selected.')));
          setState(() => _loading = false);
        }
        return;
      }

      final company = db.activeCompany!;
      final invoiceToSave = Invoice(
        id: widget.invoice?.id ?? 'inv${DateTime.now().millisecondsSinceEpoch}',
        companyId: company.id,
        customerName: _selectedClient!.businessName,
        amount: _totalAmount,
        date: _selectedDate.toIso8601String(),
        description: _descriptionController.text.trim(),
        companyNameSnapshot: company.name,
        companyCurrencySnapshot: company.currency,
        companyCurrencySymbolSnapshot: company.currencySymbol,
        companyAddressSnapshot: company.address,
        companyPhoneSnapshot: company.phone,
        companyLogoPathSnapshot: company.logoPath,
        companyCustomTermsSnapshot: company.customTerms,
        companyTaxIdSnapshot: company.taxId,
        customerEmailSnapshot: _selectedClient!.email,
        customerPhoneSnapshot: _selectedClient!.phone,
        dueDate: _dueDate.toIso8601String(),
        terms: _termsController.text.trim(),
        billToAddress: _selectedClient!.address,
        shipToAddress: _selectedClient!.address, // Assuming same for now
        taxRate: 0.0, // Per-item tax rates are used instead of global tax rate
        items: _items,
      );

      if (widget.invoice != null) {
        final error = await db.updateInvoice(invoiceToSave);
        if (error != null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
            setState(() => _loading = false);
          }
          return;
        }
      } else {
        await db.addInvoice(invoiceToSave);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invoice saved successfully!')),
        );
        Navigator.pop(context, true); // Pass true back to signal refresh
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving invoice: $e'), backgroundColor: Colors.red));
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencySymbol = MockDbService().activeCompany?.currencySymbol ?? '\$';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.invoice != null ? 'Edit Invoice' : 'Add New Invoice'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Invoice Details',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                // --- BILL FROM (Company Snapshot Data - Read Only) ---
                Card(
                  elevation: 0,
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Bill From (Company Info)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                        const SizedBox(height: 4),
                        Text(MockDbService().activeCompany?.name ?? 'Unknown Company', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        if (MockDbService().activeCompany?.address != null) Text(MockDbService().activeCompany!.address!),
                        if (MockDbService().activeCompany?.phone != null) Text('Ph: ${MockDbService().activeCompany!.phone!}'),
                        if (MockDbService().activeCompany?.taxId != null) Text('Tax ID: ${MockDbService().activeCompany!.taxId!}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // --- BILL TO (Client Selection) ---
                Autocomplete<Client>(
                  displayStringForOption: (Client option) => option.businessName,
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text == '') {
                      return const Iterable<Client>.empty();
                    }
                    final clients = MockDbService().getClientsForCompany(MockDbService().activeCompany?.id ?? '');
                    return clients.where((Client client) {
                      return client.businessName.toLowerCase().contains(textEditingValue.text.toLowerCase());
                    });
                  },
                  onSelected: (Client selection) {
                    setState(() {
                      _selectedClient = selection;
                      if (widget.invoice == null) {
                         _termsController.text = selection.paymentTerms;
                      }
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                     // Initial text setup if editing
                     if (_selectedClient != null && controller.text.isEmpty) {
                        controller.text = _selectedClient!.businessName;
                     }
                     return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      onEditingComplete: onEditingComplete,
                      decoration: const InputDecoration(
                        labelText: 'Select Client (Type to search)',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    );
                  },
                ),
                
                if (_selectedClient != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Card(
                      elevation: 0,
                      color: Colors.grey.shade100,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Bill To', style: TextStyle(fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(_selectedClient!.businessName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  Text(_selectedClient!.address),
                                  Text(_selectedClient!.email),
                                  Text(_selectedClient!.phone),
                                ],
                              ),
                            ),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                   // For now Ship To is identical to Bill To in this demo
                                  Text('Ship To', style: TextStyle(fontWeight: FontWeight.bold)),
                                  SizedBox(height: 4),
                                  Text('Same as Billing Address', style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _selectDate(context),
                        icon: const Icon(Icons.calendar_today),
                        label: Text('Invoice Date: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 20)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _selectDueDate(context),
                        icon: const Icon(Icons.event),
                        label: Text('Due Date: ${_dueDate.day}/${_dueDate.month}/${_dueDate.year}'),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 20)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _termsController, decoration: const InputDecoration(labelText: 'Terms (e.g. Due on Receipt)', border: OutlineInputBorder()))),
                    const SizedBox(width: 16),
                    const Expanded(child: SizedBox.shrink()), // Spacer since global tax is removed
                  ],
                ),
                const SizedBox(height: 24),
                
                // Line Items Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Line Items', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton.icon(onPressed: _addItem, icon: const Icon(Icons.add), label: const Text('Add Item')),
                  ],
                ),
                const Divider(),
                ..._items.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  final controllers = _itemControllers[idx];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 4,
                              child: Autocomplete<CatalogItem>(
                                displayStringForOption: (CatalogItem option) => option.name,
                                optionsBuilder: (TextEditingValue textEditingValue) {
                                  if (textEditingValue.text.isEmpty) return const Iterable<CatalogItem>.empty();
                                  final catalog = MockDbService().getCatalogItemsForCompany(MockDbService().activeCompany?.id ?? '');
                                  return catalog.where((CatalogItem option) {
                                    return option.name.toLowerCase().contains(textEditingValue.text.toLowerCase()) ||
                                           option.sku.toLowerCase().contains(textEditingValue.text.toLowerCase());
                                  });
                                },
                                onSelected: (CatalogItem selection) {
                                  _updateItem(idx,
                                    name: selection.name,
                                    sku: selection.sku,
                                    desc: selection.description,
                                    rate: selection.unitPrice,
                                    taxRate: selection.defaultTaxRate,
                                  );
                                },
                                fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                                  // Sync with our item controllers
                                  if (controller.text != controllers.name.text) {
                                    controller.text = controllers.name.text;
                                  }
                                  return TextFormField(
                                    controller: controller,
                                    focusNode: focusNode,
                                    decoration: const InputDecoration(labelText: 'Search Item / SKU', border: OutlineInputBorder()),
                                    onChanged: (val) {
                                      controllers.name.text = val;
                                      _updateItem(idx, name: val);
                                    },
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _removeItem(idx)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: controllers.description,
                                decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                                onChanged: (val) => _updateItem(idx, desc: val),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: controllers.qty,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Qty', border: OutlineInputBorder()),
                                onChanged: (val) => _updateItem(idx, qty: double.tryParse(val) ?? 0),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: controllers.rate,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Rate',
                                  border: const OutlineInputBorder(),
                                  prefixText: currencySymbol,
                                ),
                                onChanged: (val) => _updateItem(idx, rate: double.tryParse(val) ?? 0),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 1,
                              child: TextFormField(
                                controller: controllers.taxRate,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Tax%', border: OutlineInputBorder()),
                                onChanged: (val) => _updateItem(idx, taxRate: double.tryParse(val) ?? 0),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 80,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Text('$currencySymbol${item.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                      ],
                    ),
                  );
                }),
                
                // Totals
                const SizedBox(height: 16),
                const Divider(),
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 250,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Sub Total:'), Text('$currencySymbol${_subTotal.toStringAsFixed(2)}')]),
                        const SizedBox(height: 8),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Tax:'), Text('$currencySymbol${_taxAmount.toStringAsFixed(2)}')]),
                        const Divider(),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Total:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), Text('$currencySymbol${_totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))]),
                        const SizedBox(height: 8),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Balance Due:', style: TextStyle(fontWeight: FontWeight.bold)), Text('$currencySymbol${_totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold))]),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                TextField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    prefixIcon: Icon(Icons.description_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _loading ? null : _submitInvoice,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: _loading 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(widget.invoice != null ? 'Update Invoice' : 'Create Invoice', style: const TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
