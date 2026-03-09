import 'dart:io';
void main() async {
  final result = await Process.run('dart', ['analyze', '--format=json']);
  File('cleaned_analysis.json').writeAsStringSync(result.stdout as String);
}
