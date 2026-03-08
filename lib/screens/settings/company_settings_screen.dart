import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:currency_picker/currency_picker.dart';
import 'dart:convert';
import 'dart:io';
import '../../services/mock_db_service.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';

class CompanySettingsScreen extends StatefulWidget {
  const CompanySettingsScreen({super.key});
  @override
  State<CompanySettingsScreen> createState() => _CompanySettingsScreenState();
}

class _CompanySettingsScreenState extends State<CompanySettingsScreen> {
  final db = MockDbService();
  final _authService = AuthService();
  late TextEditingController _companyNameCtrl;
  late TextEditingController _taxIdCtrl;
  late TextEditingController _currencyCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _customTermsCtrl;
  String? _logoPath;
  String _currency = 'USD';
  String _currencySymbol = '\$';

  @override
  void initState() {
    super.initState();
    final company = db.activeCompany;
    _companyNameCtrl = TextEditingController(text: company?.name ?? '');
    _taxIdCtrl = TextEditingController(text: company?.taxId ?? '');
    _currency = company?.currency ?? 'USD';
    _currencySymbol = company?.currencySymbol ?? '\$';
    _currencyCtrl = TextEditingController(text: '$_currency - $_currencySymbol');
    _addressCtrl = TextEditingController(text: company?.address ?? '');
    _phoneCtrl = TextEditingController(text: company?.phone ?? '');
    _customTermsCtrl = TextEditingController(text: company?.customTerms ?? '');
    _logoPath = company?.logoPath;
  }

  @override
  void dispose() {
    _companyNameCtrl.dispose(); _taxIdCtrl.dispose(); _currencyCtrl.dispose();
    _addressCtrl.dispose(); _phoneCtrl.dispose(); _customTermsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'svg', 'ico', 'gif', 'webp', 'bmp'],
        withData: true,
      );
      if (result != null && result.files.single.bytes != null) {
        final b64 = base64Encode(result.files.single.bytes!);
        setState(() => _logoPath = 'base64:$b64');
      } else if (result != null && result.files.single.path != null) {
        setState(() => _logoPath = result.files.single.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _pickCurrency() {
    showCurrencyPicker(
      context: context,
      showFlag: true,
      showCurrencyName: true,
      showCurrencyCode: true,
      onSelect: (Currency currency) {
        setState(() {
          _currency = currency.code;
          _currencySymbol = currency.symbol;
          _currencyCtrl.text = '$_currency - $_currencySymbol';
        });
      },
    );
  }

  Future<void> _saveCompanyDetails() async {
    if (_companyNameCtrl.text.trim().isEmpty) return;
    
    final error = await db.updateCompany(
      db.activeCompany!.id,
      name: _companyNameCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      currency: _currency,
      currencySymbol: _currencySymbol,
      customTerms: _customTermsCtrl.text.trim(),
      taxId: _taxIdCtrl.text.trim(),
      logoPath: _logoPath,
    );

    if (error == null) {
      if (mounted) {
        setState(() {}); // Refresh UI
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Company settings saved.'), backgroundColor: Colors.green));
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
      }
    }
  }

  // --- Danger Zone: Delete Company (Owner only) ---
  // Step 1: First warning modal
  void _initiateDeleteCompany() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Icon(Icons.warning_amber, color: Colors.orange), SizedBox(width: 8), Text('Delete Company?')]),
        content: Text(
          'This is a permanent, irreversible action.\n\nAll data for "${db.activeCompany?.name}" — including all invoices, clients, products, and the general ledger — will be permanently deleted.\n\nAre you absolutely sure you want to continue?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () { Navigator.pop(ctx); _confirmDeleteByTyping(); },
            child: const Text('I understand, proceed', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Step 2: Type company name to confirm
  void _confirmDeleteByTyping() {
    final typingCtrl = TextEditingController();
    final companyName = db.activeCompany?.name ?? '';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Type Company Name to Confirm'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(text: TextSpan(
                style: DefaultTextStyle.of(context).style,
                children: [
                  const TextSpan(text: 'Please type '),
                  TextSpan(text: '"$companyName"', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                  const TextSpan(text: ' to proceed.'),
                ],
              )),
              const SizedBox(height: 16),
              TextField(
                controller: typingCtrl,
                decoration: const InputDecoration(hintText: 'Type company name here'),
                onChanged: (_) => setS(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: typingCtrl.text == companyName ? () { Navigator.pop(ctx); _finalPinConfirmation(); } : null,
              child: const Text('Confirm', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // Step 3: Enter Owner PIN as final gate
  void _finalPinConfirmation() {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Icon(Icons.lock, color: Colors.red), SizedBox(width: 8), Text('Enter Owner PIN')]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter your Owner PIN for final authorization. This action cannot be undone.'),
            const SizedBox(height: 16),
            TextField(
              controller: pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Owner PIN', prefixIcon: Icon(Icons.lock_outline)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
        onPressed: () async {
          final companyId = db.activeCompany!.id;
          final error = await db.deleteCompany(companyId, pinCtrl.text);
          if (mounted) Navigator.pop(ctx);
          if (error == null) {
                await db.clearSession();
                await _authService.signOut();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Company permanently deleted.'), backgroundColor: Colors.red));
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
              }
            },
            child: const Text('Delete Forever', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final company = db.activeCompany;
    if (company == null) return const Scaffold(body: Center(child: Text('No active company.')));

    return Scaffold(
      appBar: AppBar(title: const Text('Company Settings')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // --- Company Info ---
          Text('Company Details', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          
          // Logo Area
          Center(
            child: Stack(
              children: [
                GestureDetector(
                  onTap: _pickLogo,
                  child: Container(
                    width: 100, height: 100,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      image: _logoPath != null 
                        ? DecorationImage(
                            image: _logoPath!.startsWith('base64:')
                              ? MemoryImage(base64Decode(_logoPath!.substring(7))) as ImageProvider
                              : (_logoPath!.startsWith('assets/') ? AssetImage(_logoPath!) : FileImage(File(_logoPath!)) as ImageProvider),
                            fit: BoxFit.cover
                          ) 
                        : null,
                    ),
                    child: _logoPath == null ? Icon(Icons.business, size: 40, color: Theme.of(context).colorScheme.onPrimaryContainer) : null,
                  ),
                ),
                Positioned(
                  bottom: -5, right: -5,
                  child: IconButton(
                    icon: const CircleAvatar(radius: 14, child: Icon(Icons.camera_alt, size: 14)),
                    onPressed: _pickLogo,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(controller: _companyNameCtrl, decoration: const InputDecoration(labelText: 'Legal Company Name', prefixIcon: Icon(Icons.business))),
                  const SizedBox(height: 12),
                  TextField(controller: _addressCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Company Address', prefixIcon: Icon(Icons.location_on))),
                  const SizedBox(height: 12),
                  TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Contact Phone', prefixIcon: Icon(Icons.phone))),
                  const SizedBox(height: 12),
                  TextField(controller: _taxIdCtrl, decoration: const InputDecoration(labelText: 'Tax ID / GST Number', prefixIcon: Icon(Icons.receipt_long))),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _currencyCtrl, 
                    readOnly: true,
                    onTap: _pickCurrency,
                    decoration: const InputDecoration(labelText: 'Base Currency', prefixIcon: Icon(Icons.currency_exchange)),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: _customTermsCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Custom Terms & Conditions', alignLabelWithHint: true, prefixIcon: Icon(Icons.gavel))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text('Save Company Details'),
              onPressed: _saveCompanyDetails,
            ),
          ),

          const SizedBox(height: 32),

          // --- Danger Zone (Owner Only) ---
          if (db.isOwner) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red.withValues(alpha: 0.5), width: 1.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.warning_amber, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Danger Zone', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('Actions here are permanent and irreversible. Proceed with extreme caution.', style: TextStyle(color: Colors.red)),
                  const Divider(height: 24),
                  const Text('Delete Company', style: TextStyle(fontWeight: FontWeight.bold)),
                  const Text('Permanently deletes this company and ALL associated data. This cannot be recovered.'),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        foregroundColor: Colors.red,
                      ),
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('Delete This Company'),
                      onPressed: _initiateDeleteCompany,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
