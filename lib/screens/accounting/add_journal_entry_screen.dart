import 'package:flutter/material.dart';
import '../../models/account.dart';
import '../../models/journal_entry.dart';
import '../../services/mock_db_service.dart';

class AddJournalEntryScreen extends StatefulWidget {
  final JournalEntry? journalEntryToEdit;
  final bool isReadOnly;

  const AddJournalEntryScreen({super.key, this.journalEntryToEdit, this.isReadOnly = false});

  @override
  State<AddJournalEntryScreen> createState() => _AddJournalEntryScreenState();
}

class _JournalLineControllers {
  final TextEditingController debit;
  final TextEditingController credit;

  _JournalLineControllers({
    required int debitCents,
    required int creditCents,
  })  : debit = TextEditingController(text: debitCents > 0 ? (debitCents / 100).toString() : ''),
        credit = TextEditingController(text: creditCents > 0 ? (creditCents / 100).toString() : '');

  void dispose() {
    debit.dispose();
    credit.dispose();
  }
}

class _AddJournalEntryScreenState extends State<AddJournalEntryScreen> {
  final _db = MockDbService();
  final _descriptionController = TextEditingController();
  final List<JournalLine> _lines = [];
  final List<_JournalLineControllers> _lineControllers = [];
  final List<String> _lineIds = []; // Stable IDs for ValueKey
  DateTime _selectedDate = DateTime.now();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.journalEntryToEdit != null) {
      _descriptionController.text = widget.journalEntryToEdit!.description;
      _selectedDate = widget.journalEntryToEdit!.date;
      _lines.addAll(widget.journalEntryToEdit!.lines);
      for (var line in _lines) {
        _lineIds.add(DateTime.now().microsecondsSinceEpoch.toString() + _lineIds.length.toString());
        _lineControllers.add(_JournalLineControllers(debitCents: line.debitCents, creditCents: line.creditCents));
      }
    } else {
      // Start with 2 empty lines
      _addLine();
      _addLine();
    }
  }

  void _addLine() {
    setState(() {
      _lines.add(JournalLine(accountId: '', accountName: '', debitCents: 0, creditCents: 0));
      _lineIds.add(DateTime.now().microsecondsSinceEpoch.toString() + _lineIds.length.toString());
      _lineControllers.add(_JournalLineControllers(debitCents: 0, creditCents: 0));
    });
  }

  int get _totalDebits => _lines.fold(0, (sum, l) => sum + l.debitCents);
  int get _totalCredits => _lines.fold(0, (sum, l) => sum + l.creditCents);
  
  bool get _allLinesWithAmountsHaveAccounts => _lines.every((l) => (l.debitCents == 0 && l.creditCents == 0) || l.accountId.isNotEmpty);
  bool get _isBalanced => _totalDebits == _totalCredits && _totalDebits > 0 && _allLinesWithAmountsHaveAccounts;

  @override
  void dispose() {
    _descriptionController.dispose();
    for (var controller in _lineControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = _db.getAccountsForCompany(_db.activeCompany?.id ?? '');
    final currencySymbol = _db.activeCompany?.currencySymbol ?? '\$';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isReadOnly ? 'Journal Entry Details' : (widget.journalEntryToEdit == null ? 'New Journal Entry' : 'Edit Journal Entry')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                if (_loading)
                  const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()))
                else ...[
                  TextField(
                    controller: _descriptionController,
                    readOnly: widget.isReadOnly,
                    decoration: const InputDecoration(labelText: 'Description / Memo'),
                  ),
                  ListTile(
                    title: Text('Date: ${_selectedDate.toLocal().toString().split(' ')[0]}'),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: widget.isReadOnly ? null : () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) setState(() => _selectedDate = date);
                    },
                  ),
                ],
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: _lines.length,
              itemBuilder: (context, index) {
                return _buildLineItem(index, accounts, key: ValueKey(_lineIds[index]));
              },
            ),
          ),
          _buildSummaryArea(currencySymbol),
        ],
      ),
      floatingActionButton: (widget.isReadOnly) ? null : FloatingActionButton.extended(
        onPressed: _addLine,
        label: const Text('Add Line'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildLineItem(int index, List<Account> accounts, {required Key key}) {
    final line = _lines[index];
    final controllers = _lineControllers[index];
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<String>(
              initialValue: line.accountId.isEmpty ? null : line.accountId,
              decoration: const InputDecoration(labelText: 'Account'),
              items: accounts.map((a) => DropdownMenuItem(
                value: a.id,
                child: Text('${a.code} - ${a.name}'),
              )).toList(),
              onChanged: widget.isReadOnly ? null : (val) {
                final acc = accounts.firstWhere((a) => a.id == val);
                setState(() {
                  _lines[index] = JournalLine(
                    accountId: acc.id,
                    accountName: acc.name,
                    debitCents: line.debitCents,
                    creditCents: line.creditCents,
                  );
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: controllers.debit,
              readOnly: widget.isReadOnly,
              decoration: const InputDecoration(labelText: 'Debit'),
              keyboardType: TextInputType.number,
              onChanged: (val) {
                final debitVal = ((double.tryParse(val) ?? 0) * 100).toInt();
                setState(() {
                  _lines[index] = JournalLine(
                    accountId: _lines[index].accountId,
                    accountName: _lines[index].accountName,
                    debitCents: debitVal,
                    creditCents: _lines[index].creditCents, // Maintain credit
                  );
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: controllers.credit,
              readOnly: widget.isReadOnly,
              decoration: const InputDecoration(labelText: 'Credit'),
              keyboardType: TextInputType.number,
              onChanged: (val) {
                final creditVal = ((double.tryParse(val) ?? 0) * 100).toInt();
                setState(() {
                  _lines[index] = JournalLine(
                    accountId: _lines[index].accountId,
                    accountName: _lines[index].accountName,
                    debitCents: _lines[index].debitCents, // Maintain debit
                    creditCents: creditVal,
                  );
                });
              },
            ),
          ),
          if (!widget.isReadOnly) IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => setState(() {
              _lines.removeAt(index);
              _lineControllers[index].dispose();
              _lineControllers.removeAt(index);
              _lineIds.removeAt(index);
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryArea(String currencySymbol) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Debits: $currencySymbol${(_totalDebits / 100).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('Total Credits: $currencySymbol${(_totalCredits / 100).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              _isBalanced 
                ? const Row(children: [Icon(Icons.check_circle, color: Colors.green), SizedBox(width: 4), Text('Balanced', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (_totalDebits != _totalCredits)
                        Text('Out of Balance: $currencySymbol${((_totalDebits - _totalCredits).abs() / 100).toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                      if (!_allLinesWithAmountsHaveAccounts)
                        const Text('⚠️ Account not selected', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13)),
                      if (_totalDebits == 0)
                        const Text('Entry cannot be zero', style: TextStyle(color: Colors.red, fontSize: 13)),
                    ],
                  ),
            ],
          ),
          if (!widget.isReadOnly) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: (_isBalanced && !_loading) ? _saveEntry : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isBalanced ? Colors.green : Colors.grey.shade300,
                  foregroundColor: _isBalanced ? Colors.white : Colors.black45,
                  elevation: _isBalanced ? 4 : 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: _loading 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Icon(_isBalanced ? Icons.check_circle : Icons.lock_outline),
                label: Text(
                  _loading ? 'POSTING...' : (_isBalanced ? 'POST JOURNAL ENTRY' : 'PLEASE BALANCE ENTRY'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _saveEntry() async {
    setState(() => _loading = true);
    try {
      final entry = JournalEntry(
        id: widget.journalEntryToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        companyId: _db.activeCompany?.id ?? '',
        date: _selectedDate,
        description: _descriptionController.text.trim(),
        lines: _lines.where((l) => l.accountId.isNotEmpty && (l.debitCents > 0 || l.creditCents > 0)).toList(),
      );

      final error = widget.journalEntryToEdit != null 
          ? await _db.updateJournalEntry(entry)
          : await _db.addJournalEntry(entry);

      if (error == null) {
        if (mounted) {
          Navigator.pop(context, true); // Return true to indicate success
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.journalEntryToEdit != null ? 'Journal Entry Updated!' : 'Journal Entry Posted!')));
        }
      } else {
        if (mounted) {
          setState(() => _loading = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving entry: $e'), backgroundColor: Colors.red));
      }
    }
  }
}
