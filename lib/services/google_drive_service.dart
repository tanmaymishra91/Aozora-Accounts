import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'mock_db_service.dart';

class GoogleDriveService {
  static final GoogleDriveService _instance = GoogleDriveService._internal();
  factory GoogleDriveService() => _instance;
  GoogleDriveService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: '274726418465-n4cmla8fdtug0crvrm37ql5blf96c2ic.apps.googleusercontent.com',
    scopes: [
      drive.DriveApi.driveFileScope,
      'email',
    ],
  );

  final _dbService = MockDbService();
  static const _backupFileName = 'aozora_backup.json';

  Future<drive.DriveApi?> _getDriveApi() async {
    try {
      GoogleSignInAccount? account = _googleSignIn.currentUser;
      account ??= await _googleSignIn.signIn();
      if (account == null) return null;

      final httpClient = await _googleSignIn.authenticatedClient();
      if (httpClient == null) return null;

      return drive.DriveApi(httpClient);
    } catch (e) {
      return null;
    }
  }

  /// Backs up all company/staff data as a JSON file to Google Drive
  Future<String> backupToDrive() async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return 'Sign-in failed or was cancelled.';

    try {
      final data = {
        'companies': _dbService.allCompanies.map((c) => {
          'id': c.id,
          'name': c.name,
          'ownerEmail': c.ownerEmail,
        }).toList(),
        'staff': _dbService.allStaff.map((s) => {
          'id': s.id,
          'companyId': s.companyId,
          'name': s.name,
          'role': s.role,
          'pin': s.pin,
        }).toList(),
        'invoices': _dbService.allInvoices.map((i) => i.toJson()).toList(),
        'clients': _dbService.allClients.map((c) => c.toJson()).toList(),
        'catalogItems': _dbService.allCatalogItems.map((ci) => ci.toJson()).toList(),
        'accounts': _dbService.allAccounts.map((a) => a.toJson()).toList(),
        'journalEntries': _dbService.allJournalEntries.map((j) => j.toJson()).toList(),
        'timestamp': DateTime.now().toIso8601String(),
      };

      final bytes = utf8.encode(jsonEncode(data));
      final uploadMedia = drive.Media(
        Stream.value(bytes),
        bytes.length,
        contentType: 'application/json',
      );

      // Check for existing file and update, or create new
      final fileList = await driveApi.files.list(
        q: "name = '$_backupFileName' and trashed = false",
        spaces: 'drive',
        $fields: 'files(id)',
      );

      final fileMeta = drive.File()..name = _backupFileName;
      final existingFiles = fileList.files;

      if (existingFiles != null && existingFiles.isNotEmpty) {
        await driveApi.files.update(
          fileMeta,
          existingFiles.first.id!,
          uploadMedia: uploadMedia,
        );
        return '✅ Backup updated on Google Drive!';
      } else {
        await driveApi.files.create(fileMeta, uploadMedia: uploadMedia);
        return '✅ New backup created on Google Drive!';
      }
    } catch (e) {
      return 'Backup failed: $e';
    }
  }

  /// Restores data from the aozora_backup.json file on Google Drive
  Future<String> restoreFromDrive() async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return 'Sign-in failed or was cancelled.';

    try {
      final fileList = await driveApi.files.list(
        q: "name = '$_backupFileName' and trashed = false",
        spaces: 'drive',
        $fields: 'files(id)',
      );

      final existingFiles = fileList.files;
      if (existingFiles == null || existingFiles.isEmpty) {
        return 'No backup found in your Google Drive.';
      }

      final fileId = existingFiles.first.id!;

      // Download via the media API
      final Object response = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      );

      if (response is drive.Media) {
        final List<int> dataBytes = [];
        await for (final chunk in response.stream) {
          dataBytes.addAll(chunk);
        }
        final content = utf8.decode(dataBytes);
        final error = await _dbService.restoreFromBackup(content);
        if (error == null) {
          return 'Successfully restored from Google Drive!';
        } else {
          return 'Restore failed: $error';
        }
      } else {
        return 'Unexpected response format from Drive API.';
      }
    } catch (e) {
      return 'Restore failed: $e';
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }
}
