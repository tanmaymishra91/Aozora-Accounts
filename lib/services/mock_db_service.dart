import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/company.dart';
import '../models/staff.dart';
import '../models/invoice.dart';
import '../models/client.dart';
import '../models/catalog_item.dart';
import '../models/account.dart';
import '../models/journal_entry.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firestore_service.dart';

class MockDbService {
  // Singleton setup
  static final MockDbService _instance = MockDbService._internal();
  factory MockDbService() => _instance;
  MockDbService._internal();

  final FirestoreService _firestore = FirestoreService();

  // Local Data Cache (Hydrated from Firestore)
  List<Company> _companies = [];
  List<Staff> _staffList = [];
  List<Invoice> _invoices = [];
  List<Client> _clients = [];
  List<CatalogItem> _catalogItems = [];
  List<Account> _accounts = [];
  List<JournalEntry> _journalEntries = [];

  // Active Session State
  String? currentUserEmail;
  Company? activeCompany;
  Staff? activeStaff;

  // Hydration
  Future<void> loadCloudData(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    currentUserEmail = normalizedEmail;
    debugPrint('[MockDbService] loadCloudData for: $normalizedEmail');
    
    // For Guest@demo, we try to load from local storage backup first
    if (normalizedEmail == 'guest@demo') {
      await _loadLocalBackup();
      return;
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      final cloudCompanies = await _firestore.getCompaniesForUser(normalizedEmail, uid: user?.uid);
      debugPrint('[MockDbService] Found ${cloudCompanies.length} companies in cloud');
      
      if (cloudCompanies.isNotEmpty || _companies.isEmpty) {
        _companies = cloudCompanies;
      }
      
      // Pre-fetch Staff for ALL user companies for instant switching
      if (_companies.isNotEmpty) {
        final companyIds = _companies.map((c) => c.id).toList();
        _staffList = await _firestore.getStaffForCompanies(companyIds);
        debugPrint('[MockDbService] Pre-fetched ${_staffList.length} staff profiles');
      }
      
      // Clear other data as we are in a fresh cloud load state
      _invoices.clear();
      _clients.clear();
      _catalogItems.clear();
      _accounts.clear();
      _journalEntries.clear();
    } catch (e) {
      debugPrint('[MockDbService] loadCloudData Error: $e');
    }
  }

  Future<void> _saveLocalBackup() async {
    // Only backup locally if in Guest Mode to avoid mixing cloud data
    if (currentUserEmail?.toLowerCase() != 'guest@demo') return;

    final prefs = await SharedPreferences.getInstance();
    final data = {
      'companies': _companies.map((c) => c.toJson()).toList(),
      'staff': _staffList.map((s) => s.toJson()).toList(),
      'invoices': _invoices.map((i) => i.toJson()).toList(),
      'clients': _clients.map((c) => c.toJson()).toList(),
      'catalogItems': _catalogItems.map((i) => i.toJson()).toList(),
      'accounts': _accounts.map((a) => a.toJson()).toList(),
      'journalEntries': _journalEntries.map((j) => j.toJson()).toList(),
    };
    await prefs.setString('local_guest_backup', jsonEncode(data));
  }

  Future<void> _loadLocalBackup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('local_guest_backup');
      if (jsonStr == null) {
        _companies.clear();
        _staffList.clear();
        _invoices.clear();
        _clients.clear();
        _catalogItems.clear();
        _accounts.clear();
        _journalEntries.clear();
        return;
      }

      final data = jsonDecode(jsonStr);
      _companies = (data['companies'] as List? ?? []).map((e) => Company.fromJson(e)).toList();
      _staffList = (data['staff'] as List? ?? []).map((e) => Staff.fromJson(e)).toList();
      _invoices = (data['invoices'] as List? ?? []).map((e) => Invoice.fromJson(e)).toList();
      _clients = (data['clients'] as List? ?? []).map((e) => Client.fromJson(e)).toList();
      _catalogItems = (data['catalogItems'] as List? ?? []).map((e) => CatalogItem.fromJson(e)).toList();
      _accounts = (data['accounts'] as List? ?? []).map((e) => Account.fromJson(e)).toList();
      _journalEntries = (data['journalEntries'] as List? ?? []).map((e) => JournalEntry.fromJson(e)).toList();
    } catch (e) {
      // Silent catch
    }
  }

  Future<void> loadCompanyData(String companyId, {bool isLazy = false}) async {
    // Guest Mode is strictly local; skip cloud fetching to prevent hangs/timeouts
    if (currentUserEmail?.toLowerCase() == 'guest@demo') return;

    if (isLazy) {
      // Check if staff are already pre-fetched (warm cache)
      final hasStaff = _staffList.any((s) => s.companyId == companyId);
      if (!hasStaff) {
        // Phase 1: Critical — load staff profiles if missing
        _staffList = await _firestore.getStaffForCompany(companyId);
      }
      // Phase 2: Background — load the rest of the business data
      _loadRemainingData(companyId);
    } else {
      // Full parallel load (for session restoration or where completeness is required)
      final results = await Future.wait([
        _firestore.getStaffForCompany(companyId),
        _firestore.getInvoicesForCompany(companyId),
        _firestore.getClientsForCompany(companyId),
        _firestore.getCatalogItemsForCompany(companyId),
        _firestore.getAccountsForCompany(companyId),
        _firestore.getJournalEntriesForCompany(companyId),
      ]);

      _staffList = results[0] as List<Staff>;
      _invoices = results[1] as List<Invoice>;
      _clients = results[2] as List<Client>;
      _catalogItems = results[3] as List<CatalogItem>;
      _accounts = results[4] as List<Account>;
      _journalEntries = results[5] as List<JournalEntry>;
    }
  }

  Future<void> _loadRemainingData(String companyId) async {
    try {
      final results = await Future.wait([
        _firestore.getInvoicesForCompany(companyId),
        _firestore.getClientsForCompany(companyId),
        _firestore.getCatalogItemsForCompany(companyId),
        _firestore.getAccountsForCompany(companyId),
        _firestore.getJournalEntriesForCompany(companyId),
      ]);

      _invoices = results[0] as List<Invoice>;
      _clients = results[1] as List<Client>;
      _catalogItems = results[2] as List<CatalogItem>;
      _accounts = results[3] as List<Account>;
      _journalEntries = results[4] as List<JournalEntry>;
    } catch (e) {
      // Silent catch for background loading errors
    }
  }

  // Getters for backup/restore
  List<Company> get allCompanies => List.unmodifiable(_companies);
  List<Staff> get allStaff => List.unmodifiable(_staffList);
  List<Invoice> get allInvoices => List.unmodifiable(_invoices);
  List<Client> get allClients => List.unmodifiable(_clients);
  List<CatalogItem> get allCatalogItems => List.unmodifiable(_catalogItems);
  List<Account> get allAccounts => List.unmodifiable(_accounts);
  List<JournalEntry> get allJournalEntries => List.unmodifiable(_journalEntries);

  void setCurrentUser(String email) {
    currentUserEmail = email;
  }

  // --- Session Persistence ---

  Future<void> saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userEmail', currentUserEmail ?? '');
    await prefs.setString('companyId', activeCompany?.id ?? '');
    await prefs.setString('staffId', activeStaff?.id ?? '');
  }

  /// Returns true if a valid session was restored
  Future<bool> restoreSession(String firebaseEmail) async {
    final email = firebaseEmail.trim().toLowerCase();
    debugPrint('[MockDbService] restoreSession attempt for: $email');
    
    final prefs = await SharedPreferences.getInstance();
    final companyId = prefs.getString('companyId') ?? '';
    final staffId = prefs.getString('staffId') ?? '';

    currentUserEmail = email;

    try {
      await loadCloudData(email);
      debugPrint('[MockDbService] SharedPreferences has companyId: "$companyId", staffId: "$staffId"');
      
      if (companyId.isEmpty || staffId.isEmpty) {
        debugPrint('[MockDbService] Session incomplete: missing company or staff ID');
        return false;
      }
      
      await loadCompanyData(companyId);

      final company = _companies.firstWhere((c) => c.id == companyId);
      final staff = _staffList.firstWhere((s) => s.id == staffId);
      activeCompany = company;
      activeStaff = staff;
      debugPrint('[MockDbService] Session restored successfully for ${company.name}');
      return true;
    } catch (e) {
      debugPrint('[MockDbService] restoreSession failed: $e');
      return false;
    }
  }

  Future<void> clearSession() async {
    currentUserEmail = null;
    activeCompany = null;
    activeStaff = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // --- Auth & Role Helpers ---

  bool get isAdmin => activeStaff?.isOwnerOrAdmin ?? false;
  bool get isOwnerOrAdmin => isAdmin; // Alias for screens
  bool get isOwner => activeStaff?.staffRole == StaffRole.owner;

  bool verifyPin(String pin) => activeStaff?.pin == pin;

  bool verifyOwnerPin(String companyId, String pin) {
    // Finds the Owner for this company and verifies their PIN
    final owners = _staffList.where(
      (s) => s.companyId == companyId && s.staffRole == StaffRole.owner
    );
    return owners.any((o) => o.pin == pin);
  }

  // --- Company & Staff Methods ---

  Future<Company> createCompany(String name, String ownerEmail) async {
    // Enforce email/UID normalization and use authenticated user as source of truth
    final user = FirebaseAuth.instance.currentUser;
    final authEmail = user?.email?.toLowerCase() ?? ownerEmail.toLowerCase().trim();
    final authUid = user?.uid;
    
    final newCompany = Company(
      id: 'c${DateTime.now().millisecondsSinceEpoch}', 
      name: name.trim(), 
      ownerEmail: authEmail,
      ownerUid: authUid,
    );
    
    _companies.add(newCompany);
    if (authEmail != 'guest@demo') {
      await _firestore.saveCompany(newCompany);
    }
    await _saveLocalBackup();
    return newCompany;
  }

  Future<String?> addCompany(String name, String ownerEmail, String pin) async {
    if (!verifyPin(pin)) return 'Invalid PIN. Authorization failed.';
    final id = 'c${DateTime.now().millisecondsSinceEpoch}';
    final newComp = Company(id: id, name: name, ownerEmail: ownerEmail);
    _companies.add(newComp);
    if (ownerEmail.toLowerCase() != 'guest@demo') {
      await _firestore.saveCompany(newComp);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<String?> updateCompany(String companyId, {String? name, String? logoPath, String? address, String? phone, String? currency, String? currencySymbol, String? customTerms, String? taxId}) async {
    if (!isOwner) return 'Unauthorized. Only the Owner can update company settings.';
    final idx = _companies.indexWhere((c) => c.id == companyId);
    if (idx == -1) return 'Company not found.';
    final existing = _companies[idx];
    _companies[idx] = Company(
      id: existing.id,
      name: name ?? existing.name,
      ownerEmail: existing.ownerEmail,
      logoPath: logoPath ?? existing.logoPath,
      address: address ?? existing.address,
      phone: phone ?? existing.phone,
      currency: currency ?? existing.currency,
      currencySymbol: currencySymbol ?? existing.currencySymbol,
      customTerms: customTerms ?? existing.customTerms,
      taxId: taxId ?? existing.taxId,
    );
    if (activeCompany?.id == companyId) {
      activeCompany = _companies[idx];
      await saveSession();
    }
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveCompany(_companies[idx]);
    }
    await _saveLocalBackup();
    return null;
  }

  List<Company> getCompaniesForUser(String email) {
    return _companies.where((c) => c.ownerEmail.toLowerCase() == email.toLowerCase()).toList();
  }

  Future<Staff> addStaff(Staff newStaff, String adminPin) async {
    _staffList.add(newStaff);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveStaff(newStaff);
    }
    await _saveLocalBackup();
    return newStaff;
  }

  Future<void> updateStaffProfile(String staffId, {String? name, String? phone, String? dob, String? timezone, String? profilePicturePath}) async {
    final idx = _staffList.indexWhere((s) => s.id == staffId);
    if (idx != -1) {
      _staffList[idx] = _staffList[idx].copyWith(
        name: name,
        phone: phone,
        dob: dob,
        timezone: timezone,
        profilePicturePath: profilePicturePath,
      );
      // Update activeStaff if it's the same person
      if (activeStaff?.id == staffId) {
        activeStaff = _staffList[idx];
        await saveSession();
      }
      if (currentUserEmail?.toLowerCase() != 'guest@demo') {
        await _firestore.saveStaff(_staffList[idx]);
      }
      await _saveLocalBackup();
    }
  }

  Future<String?> changePin(String staffId, String oldPin, String newPin) async {
    final idx = _staffList.indexWhere((s) => s.id == staffId);
    if (idx == -1) return 'Staff not found.';
    if (_staffList[idx].pin != oldPin) return 'Current PIN is incorrect.';
    _staffList[idx] = _staffList[idx].copyWith(pin: newPin);
    if (activeStaff?.id == staffId) {
      activeStaff = _staffList[idx];
      await saveSession();
    }
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveStaff(_staffList[idx]);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<String?> deleteStaffAccount(String staffId, String ownerPin) async {
    final companyId = activeCompany?.id ?? '';
    if (!verifyOwnerPin(companyId, ownerPin)) return 'Invalid Owner PIN. Authorization failed.';
    _staffList.removeWhere((s) => s.id == staffId);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.deleteStaff(staffId);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<String?> deleteCompany(String companyId, String ownerPin) async {
    if (!verifyOwnerPin(companyId, ownerPin)) return 'Invalid Owner PIN. Authorization failed.';
    _companies.removeWhere((c) => c.id == companyId);
    _staffList.removeWhere((s) => s.companyId == companyId);
    _invoices.removeWhere((i) => i.companyId == companyId);
    _clients.removeWhere((c) => c.companyId == companyId);
    _catalogItems.removeWhere((i) => i.companyId == companyId);
    _accounts.removeWhere((a) => a.companyId == companyId);
    _journalEntries.removeWhere((j) => j.companyId == companyId);
    activeCompany = null;
    activeStaff = null;
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.deleteCompany(companyId);
    }
    await saveSession();
    await _saveLocalBackup();
    return null;
  }

  List<Staff> getStaffForCompany(String companyId) {
    return _staffList.where((s) => s.companyId == companyId).toList();
  }

  Future<bool> verifyStaffPin(String staffId, String pin) async {
    try {
      final staff = _staffList.firstWhere((s) => s.id == staffId);
      if (staff.pin == pin) {
        activeStaff = staff;
        await saveSession();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // --- Invoice/Client/Catalog Methods ---
  
  Future<void> addInvoice(Invoice invoice) async {
    _invoices.add(invoice);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveInvoice(invoice);
    }
    await _saveLocalBackup();
  }

  List<Invoice> getInvoicesForCompany(String companyId) {
    return _invoices.where((i) => i.companyId == companyId).toList();
  }

  Future<String?> deleteInvoice(String id) async {
    if (!isAdmin) return 'Unauthorized. Only Admins can delete records.';
    _invoices.removeWhere((i) => i.id == id);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.deleteInvoice(id);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<String?> updateInvoice(Invoice updated) async {
    if (!isAdmin) return 'Unauthorized. Only Admins can edit records.';
    final idx = _invoices.indexWhere((i) => i.id == updated.id);
    if (idx == -1) return 'Invoice not found.';
    _invoices[idx] = updated;
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveInvoice(updated);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<String?> addClient(Client client) async {
    final index = _clients.indexWhere((c) => c.id == client.id);
    if (index != -1) {
      _clients[index] = client;
    } else {
      _clients.add(client);
    }
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveClient(client);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<String?> updateClient(String id, {
    String? businessName,
    String? address,
    String? primaryContactName,
    String? email,
    String? phone,
    String? paymentTerms,
    String? gstTaxId,
  }) async {
    if (!isAdmin) return 'Unauthorized. Only Admins can edit records.';
    final idx = _clients.indexWhere((c) => c.id == id);
    if (idx == -1) return 'Client not found.';
    final existing = _clients[idx];
    _clients[idx] = Client(
      id: existing.id,
      companyId: existing.companyId,
      businessName: businessName ?? existing.businessName,
      address: address ?? existing.address,
      primaryContactName: primaryContactName ?? existing.primaryContactName,
      email: email ?? existing.email,
      phone: phone ?? existing.phone,
      paymentTerms: paymentTerms ?? existing.paymentTerms,
      gstTaxId: gstTaxId ?? existing.gstTaxId,
    );
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveClient(_clients[idx]);
    }
    await _saveLocalBackup();
    return null;
  }

  List<Client> getClientsForCompany(String companyId) {
    return _clients.where((c) => c.companyId == companyId).toList();
  }

  Future<String?> deleteClient(String id) async {
    if (!isAdmin) return 'Unauthorized. Only Admins can delete records.';
    
    final client = _clients.firstWhere(
      (c) => c.id == id, 
      orElse: () => Client(id: '', companyId: '', businessName: '', primaryContactName: '', email: '', phone: '', address: '')
    );
    if (client.id.isEmpty) return 'Client not found.';

    // Check if client is used in any invoice
    final isUsed = _invoices.any((i) => i.customerName == client.businessName);
    if (isUsed) return 'Cannot delete client. This client is referenced in existing invoices.';

    _clients.removeWhere((c) => c.id == id);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.deleteClient(id);
    }
    await _saveLocalBackup();
    return null;
  }

  // Alias for StaffManagementScreen — requires Admin check (owner can always remove)
  Future<String?> deleteStaff(String id) async {
    if (!isAdmin) return 'Unauthorized. Only Admins can remove staff.';
    if (id == activeStaff?.id) return 'You cannot remove yourself.';
    _staffList.removeWhere((s) => s.id == id);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.deleteStaff(id);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<void> addCatalogItem(CatalogItem item) async {
    final index = _catalogItems.indexWhere((i) => i.id == item.id);
    if (index != -1) {
      _catalogItems[index] = item;
    } else {
      _catalogItems.add(item);
    }
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveCatalogItem(item);
    }
    await _saveLocalBackup();
  }

  Future<String?> deleteCatalogItem(String id) async {
    if (!isAdmin) return 'Unauthorized. Only Admins can delete records.';
    
    final item = _catalogItems.firstWhere(
      (i) => i.id == id, 
      orElse: () => CatalogItem(id: '', companyId: '', name: '', unitPrice: 0)
    );
    if (item.id.isEmpty) return 'Product not found.';

    // Check if item is used in any invoice
    final isUsed = _invoices.any((inv) => inv.items.any((i) => i.name == item.name || (item.sku.isNotEmpty && i.sku == item.sku)));
    if (isUsed) return 'Cannot delete product. This item is referenced in existing invoices.';

    _catalogItems.removeWhere((i) => i.id == id);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.deleteCatalogItem(id);
    }
    await _saveLocalBackup();
    return null;
  }

  List<CatalogItem> getCatalogItemsForCompany(String companyId) {
    return _catalogItems.where((i) => i.companyId == companyId).toList();
  }

  // --- ERP / Accounting Methods ---

  Future<void> addAccount(Account account) async {
    final index = _accounts.indexWhere((a) => a.id == account.id);
    if (index != -1) {
      _accounts[index] = account;
    } else {
      _accounts.add(account);
    }
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveAccount(account);
    }
    await _saveLocalBackup();
  }

  List<Account> getAccountsForCompany(String companyId) {
    return _accounts.where((a) => a.companyId == companyId).toList();
  }

  Future<String?> deleteAccount(String id) async {
    if (!isAdmin) return 'Unauthorized. Only Admins can delete accounts.';
    
    // Check if account is used in any journal entry
    final isUsed = _journalEntries.any((j) => j.lines.any((l) => l.accountId == id));
    if (isUsed) return 'Cannot delete account. This account has active journal entries.';

    _accounts.removeWhere((a) => a.id == id);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.deleteAccount(id);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<String?> addJournalEntry(JournalEntry entry) async {
    if (!entry.isBalanced) {
      return 'Error: Journal entry is not balanced (Debits must equal Credits).';
    }
    _journalEntries.add(entry);
    if (currentUserEmail?.toLowerCase() != 'guest@demo') {
      await _firestore.saveJournalEntry(entry);
    }
    await _saveLocalBackup();
    return null;
  }

  Future<String?> updateJournalEntry(JournalEntry entry) async {
    if (!entry.isBalanced) {
      return 'Error: Journal entry is not balanced.';
    }
    final index = _journalEntries.indexWhere((j) => j.id == entry.id);
    if (index != -1) {
      _journalEntries[index] = entry;
      if (currentUserEmail?.toLowerCase() != 'guest@demo') {
        await _firestore.saveJournalEntry(entry);
      }
      await _saveLocalBackup();
      return null;
    }
    return 'Journal entry not found.';
  }

  Future<String?> deleteJournalEntry(String id) async {
    final index = _journalEntries.indexWhere((j) => j.id == id);
    if (index != -1) {
      _journalEntries.removeAt(index);
      if (currentUserEmail?.toLowerCase() != 'guest@demo') {
        await _firestore.deleteJournalEntry(id);
      }
      await _saveLocalBackup();
      return null;
    }
    return 'Journal entry not found.';
  }

  List<JournalEntry> getJournalEntriesForCompany(String companyId) {
    return _journalEntries.where((j) => j.companyId == companyId).toList();
  }

  Future<String?> restoreFromBackup(String jsonContent) async {
    try {
      final Map<String, dynamic> data = jsonDecode(jsonContent);
      final companiesRaw = data['companies'] as List<dynamic>?;
      final staffRaw = data['staff'] as List<dynamic>?;
      final invoicesRaw = data['invoices'] as List<dynamic>? ?? [];
      final clientsRaw = data['clients'] as List<dynamic>? ?? [];
      final catalogRaw = data['catalogItems'] as List<dynamic>? ?? [];
      final accountsRaw = data['accounts'] as List<dynamic>? ?? [];
      final journalRaw = data['journalEntries'] as List<dynamic>? ?? [];
      if (companiesRaw == null || staffRaw == null) return 'Invalid backup format.';

      // Get the current authenticated user to stamp ownership on restored docs
      final currentUser = FirebaseAuth.instance.currentUser;
      final currentUid = currentUser?.uid;
      final currentEmail = currentUser?.email?.toLowerCase() ?? currentUserEmail ?? '';

      final isGuest = currentUserEmail?.toLowerCase() == 'guest@demo';

      _companies.clear();
      for (var e in companiesRaw) {
        final comp = Company.fromJson(e);
        // Re-stamp with the current authenticated user's credentials so
        // Firestore security rules always accept the write on restore.
        final ownedComp = Company(
          id: comp.id,
          name: comp.name,
          ownerEmail: currentEmail.isNotEmpty ? currentEmail : comp.ownerEmail,
          ownerUid: currentUid ?? comp.ownerUid,
          logoPath: comp.logoPath,
          address: comp.address,
          phone: comp.phone,
          currency: comp.currency,
          currencySymbol: comp.currencySymbol,
          customTerms: comp.customTerms,
          taxId: comp.taxId,
        );
        _companies.add(ownedComp);
        if (!isGuest) await _firestore.saveCompany(ownedComp);
      }

      _staffList.clear();
      for (var e in staffRaw) {
        final staff = Staff.fromJson(e);
        _staffList.add(staff);
        if (!isGuest) await _firestore.saveStaff(staff);
      }

      _invoices.clear();
      for (var e in invoicesRaw) {
        final inv = Invoice.fromJson(e);
        _invoices.add(inv);
        if (!isGuest) await _firestore.saveInvoice(inv);
      }

      _clients.clear();
      for (var e in clientsRaw) {
        final client = Client.fromJson(e);
        _clients.add(client);
        if (!isGuest) await _firestore.saveClient(client);
      }

      _catalogItems.clear();
      for (var e in catalogRaw) {
        final item = CatalogItem.fromJson(e);
        _catalogItems.add(item);
        if (!isGuest) await _firestore.saveCatalogItem(item);
      }

      _accounts.clear();
      for (var e in accountsRaw) {
        final acc = Account.fromJson(e);
        _accounts.add(acc);
        if (!isGuest) await _firestore.saveAccount(acc);
      }

      _journalEntries.clear();
      for (var e in journalRaw) {
        final entry = JournalEntry.fromJson(e);
        _journalEntries.add(entry);
        if (!isGuest) await _firestore.saveJournalEntry(entry);
      }

      // Reset active session state to force re-selection or fresh load
      activeCompany = null;
      activeStaff = null;
      
      await _saveLocalBackup();
      await saveSession();

      return null; // null = success
    } catch (e) {
      return 'Restore error: $e';
    }
  }
}
