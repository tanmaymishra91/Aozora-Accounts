import 'dart:convert';
import 'dart:typed_data';
import '../services/backup/file_saver.dart' as fs;
import '../services/mock_db_service.dart';

class BackupService {
  static const String _backupVersion = '1.0';

  /// Download a JSON backup of all data
  static Future<void> downloadBackup() async {
    final db = MockDbService();
    final data = {
      'version': _backupVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'companies': db.allCompanies.map((c) => c.toJson()).toList(),
      'staff': db.allStaff.map((s) => s.toJson()).toList(),
      'invoices': db.allInvoices.map((i) => i.toJson()).toList(),
      'clients': db.allClients.map((c) => c.toJson()).toList(),
      'catalogItems': db.allCatalogItems.map((i) => i.toJson()).toList(),
      'accounts': db.allAccounts.map((a) => a.toJson()).toList(),
      'journalEntries': db.allJournalEntries.map((j) => j.toJson()).toList(),
    };

    final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
    final bytes = Uint8List.fromList(utf8.encode(jsonStr));
    final fileName = 'aozora_backup_${DateTime.now().millisecondsSinceEpoch}.json';

    await fs.FileSaver.save(fileName, bytes);
  }

  /// Restore from JSON data string
  static Future<String?> importBackup(String jsonStr) async {
    final db = MockDbService();
    return await db.restoreFromBackup(jsonStr);
  }
}
