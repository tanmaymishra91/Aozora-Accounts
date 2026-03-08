// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:convert';
// ignore: depend_on_referenced_packages
// ignore: deprecated_member_use
import 'dart:html' as html;
import '../services/mock_db_service.dart';

class BackupService {
  static const String _backupVersion = '1.0';

  /// Download a JSON backup of all data
  static void downloadBackup() {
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
    final bytes = utf8.encode(jsonStr);
    final blob = html.Blob([bytes], 'application/json');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.document.createElement('a') as html.AnchorElement
      ..href = url
      ..style.display = 'none'
      ..download = 'aozora_backup_${DateTime.now().millisecondsSinceEpoch}.json';
    html.document.body!.children.add(anchor);
    anchor.click();
    html.document.body!.children.remove(anchor);
    html.Url.revokeObjectUrl(url);
  }

  /// Restore from JSON data string
  static Future<String?> importBackup(String jsonStr) async {
    final db = MockDbService();
    return await db.restoreFromBackup(jsonStr);
  }
}
