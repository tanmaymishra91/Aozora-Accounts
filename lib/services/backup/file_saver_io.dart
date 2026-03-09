import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

class FileSaver {
  static Future<void> save(String fileName, Uint8List bytes) async {
    final String? outputFile = await FilePicker.platform.saveFile(
      dialogTitle: 'Select where to save the backup:',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (outputFile != null) {
      final file = File(outputFile);
      await file.writeAsBytes(bytes);
    }
  }
}
