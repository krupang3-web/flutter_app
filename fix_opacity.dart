import 'dart:io';

void main() {
  final dir = Directory('lib');
  if (!dir.existsSync()) {
    print('lib directory not found');
    return;
  }

  // Regex to match .withOpacity(number)
  // we use a simple regex replacing .withOpacity(x) with .withValues(alpha: x)
  final opacityRegex = RegExp(r'\.withOpacity\(([^)]+)\)');
  int totalReplaced = 0;

  for (var entity in dir.listSync(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final content = entity.readAsStringSync();
      if (content.contains('.withOpacity(')) {
        final newContent = content.replaceAllMapped(opacityRegex, (match) {
          final val = match.group(1);
          return '.withValues(alpha: $val)';
        });
        
        if (content != newContent) {
          entity.writeAsStringSync(newContent);
          totalReplaced++;
          print('Updated ${entity.path}');
        }
      }
    }
  }
  print('Total files updated: $totalReplaced');
}
