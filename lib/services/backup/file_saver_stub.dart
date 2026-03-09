import 'dart:typed_data';

abstract class FileSaver {
  static Future<void> save(String fileName, Uint8List bytes) async {
    throw UnimplementedError('FileSaver.save() has not been implemented.');
  }
}
