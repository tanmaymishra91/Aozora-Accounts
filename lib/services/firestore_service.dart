import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/company.dart';
import '../models/staff.dart';
import '../models/invoice.dart';
import '../models/client.dart';
import '../models/catalog_item.dart';
import '../models/account.dart';
import '../models/journal_entry.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Companies ---
  Future<void> saveCompany(Company company) async {
    await _db.collection('companies').doc(company.id).set(company.toJson());
  }
  
  Future<void> deleteCompany(String companyId) async {
    final batch = _db.batch();
    
    // Delete the company doc
    batch.delete(_db.collection('companies').doc(companyId));

    // Helper to find and delete related docs
    Future<void> addDeleteTasks(String collectionName) async {
      final snap = await _db.collection(collectionName).where('companyId', isEqualTo: companyId).get();
      for (var doc in snap.docs) {
        batch.delete(doc.reference);
      }
    }

    // Add all related items to the batch
    await addDeleteTasks('staff');
    await addDeleteTasks('invoices');
    await addDeleteTasks('clients');
    await addDeleteTasks('catalogItems');
    await addDeleteTasks('accounts');
    await addDeleteTasks('journalEntries');

    await batch.commit();
  }

  Future<List<Company>> getCompaniesForUser(String email, {String? uid}) async {
    Query query = _db.collection('companies');
    if (uid != null) {
      query = query.where('ownerUid', isEqualTo: uid);
    } else {
      query = query.where('ownerEmail', isEqualTo: email);
    }
    final snap = await query.get();
    return snap.docs.map((d) => Company.fromJson(d.data() as Map<String, dynamic>)).toList();
  }

  // --- Staff ---
  Future<void> saveStaff(Staff staff) async {
    await _db.collection('staff').doc(staff.id).set(staff.toJson());
  }

  Future<void> deleteStaff(String staffId) async {
    await _db.collection('staff').doc(staffId).delete();
  }

  Future<List<Staff>> getStaffForCompany(String companyId) async {
    final snap = await _db.collection('staff').where('companyId', isEqualTo: companyId).get();
    return snap.docs.map((d) => Staff.fromJson(d.data())).toList();
  }

  Future<List<Staff>> getStaffForCompanies(List<String> companyIds) async {
    if (companyIds.isEmpty) return [];
    // Firestore whereIn limit is 30, which is plenty for our multi-workspace setup
    final snap = await _db.collection('staff').where('companyId', whereIn: companyIds).get();
    return snap.docs.map((d) => Staff.fromJson(d.data())).toList();
  }

  // --- Invoices ---
  Future<void> saveInvoice(Invoice invoice) async {
    await _db.collection('invoices').doc(invoice.id).set(invoice.toJson());
  }

  Future<void> deleteInvoice(String invoiceId) async {
    await _db.collection('invoices').doc(invoiceId).delete();
  }

  Future<List<Invoice>> getInvoicesForCompany(String companyId) async {
    final snap = await _db.collection('invoices').where('companyId', isEqualTo: companyId).get();
    return snap.docs.map((d) => Invoice.fromJson(d.data())).toList();
  }

  // --- Clients ---
  Future<void> saveClient(Client client) async {
    await _db.collection('clients').doc(client.id).set(client.toJson());
  }

  Future<void> deleteClient(String clientId) async {
    await _db.collection('clients').doc(clientId).delete();
  }

  Future<List<Client>> getClientsForCompany(String companyId) async {
    final snap = await _db.collection('clients').where('companyId', isEqualTo: companyId).get();
    return snap.docs.map((d) => Client.fromJson(d.data())).toList();
  }

  // --- Catalog Items ---
  Future<void> saveCatalogItem(CatalogItem item) async {
    await _db.collection('catalogItems').doc(item.id).set(item.toJson());
  }

  Future<void> deleteCatalogItem(String itemId) async {
    await _db.collection('catalogItems').doc(itemId).delete();
  }

  Future<List<CatalogItem>> getCatalogItemsForCompany(String companyId) async {
    final snap = await _db.collection('catalogItems').where('companyId', isEqualTo: companyId).get();
    return snap.docs.map((d) => CatalogItem.fromJson(d.data())).toList();
  }

  // --- Accounts ---
  Future<void> saveAccount(Account account) async {
    await _db.collection('accounts').doc(account.id).set(account.toJson());
  }

  Future<void> deleteAccount(String accountId) async {
    await _db.collection('accounts').doc(accountId).delete();
  }

  Future<List<Account>> getAccountsForCompany(String companyId) async {
    final snap = await _db.collection('accounts').where('companyId', isEqualTo: companyId).get();
    return snap.docs.map((d) => Account.fromJson(d.data())).toList();
  }

  // --- Journal Entries ---
  Future<void> saveJournalEntry(JournalEntry entry) async {
    await _db.collection('journalEntries').doc(entry.id).set(entry.toJson());
  }
  
  Future<void> deleteJournalEntry(String entryId) async {
    await _db.collection('journalEntries').doc(entryId).delete();
  }

  Future<List<JournalEntry>> getJournalEntriesForCompany(String companyId) async {
    final snap = await _db.collection('journalEntries').where('companyId', isEqualTo: companyId).get();
    return snap.docs.map((d) => JournalEntry.fromJson(d.data())).toList();
  }
}
