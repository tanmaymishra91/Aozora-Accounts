import 'package:flutter/material.dart';
import '../../models/client.dart';
import '../../services/mock_db_service.dart';

class AddClientScreen extends StatefulWidget {
  final Client? clientToEdit;
  final bool isReadOnly;

  const AddClientScreen({super.key, this.clientToEdit, this.isReadOnly = false});

  @override
  State<AddClientScreen> createState() => _AddClientScreenState();
}

class _AddClientScreenState extends State<AddClientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameCtrl = TextEditingController();
  final _contactNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _termsCtrl = TextEditingController(text: 'Net 30');
  final _gstTaxIdCtrl = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.clientToEdit != null) {
      _businessNameCtrl.text = widget.clientToEdit!.businessName;
      _contactNameCtrl.text = widget.clientToEdit!.primaryContactName;
      _emailCtrl.text = widget.clientToEdit!.email;
      _phoneCtrl.text = widget.clientToEdit!.phone;
      _addressCtrl.text = widget.clientToEdit!.address;
      _termsCtrl.text = widget.clientToEdit!.paymentTerms;
      _gstTaxIdCtrl.text = widget.clientToEdit!.gstTaxId ?? '';
    }
  }

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _contactNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _termsCtrl.dispose();
    _gstTaxIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveClient() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _loading = true);

    try {
      final db = MockDbService();
      final gstValue = _gstTaxIdCtrl.text.trim().isEmpty ? null : _gstTaxIdCtrl.text.trim();

      if (widget.clientToEdit == null) {
        final newClient = Client(
          id: 'client${DateTime.now().millisecondsSinceEpoch}',
          companyId: db.activeCompany!.id,
          businessName: _businessNameCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          primaryContactName: _contactNameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          paymentTerms: _termsCtrl.text.trim(),
          gstTaxId: gstValue,
        );
        final error = await db.addClient(newClient);
        if (error == null) {
          if (mounted) {
            Navigator.pop(context, true);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Client added successfully.'), backgroundColor: Colors.green));
          }
        } else {
          if (mounted) {
            setState(() => _loading = false);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
          }
        }
      } else {
        final error = await db.updateClient(
          widget.clientToEdit!.id,
          businessName: _businessNameCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          primaryContactName: _contactNameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          paymentTerms: _termsCtrl.text.trim(),
          gstTaxId: gstValue,
        );
        if (error == null) {
          if (mounted) {
            Navigator.pop(context, true);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Client updated successfully.'), backgroundColor: Colors.green));
          }
        } else {
          if (mounted) {
            setState(() => _loading = false);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving client: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isReadOnly ? 'Client Details' : (widget.clientToEdit == null ? 'Add Client' : 'Edit Client')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _businessNameCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(labelText: 'Business Name', border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contactNameCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(labelText: 'Primary Contact Name', border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _emailCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(labelText: 'Email Address', border: OutlineInputBorder()),
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _phoneCtrl,
                      readOnly: widget.isReadOnly,
                      decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder()),
                      keyboardType: TextInputType.phone,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(labelText: 'Billing Address', border: OutlineInputBorder()),
                maxLines: 3,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _gstTaxIdCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(
                  labelText: 'GST / Tax ID (optional)',
                  hintText: 'e.g. GSTIN, VAT No., EIN...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.receipt_long_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _termsCtrl,
                readOnly: widget.isReadOnly,
                decoration: const InputDecoration(labelText: 'Default Payment Terms (e.g., Net 30)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 32),
                if (!widget.isReadOnly)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _saveClient,
                    child: _loading 
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(widget.clientToEdit == null ? 'Save Client' : 'Update Client'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
