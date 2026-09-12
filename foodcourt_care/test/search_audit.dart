import 'dart:io';

void main() {
  final dir = Directory('lib');
  final terms = ['dummy', 'fake', 'mock', 'sample', 'hardcoded', 'List.generate', 'const [', 'assets/images/'];
  
  if (!dir.existsSync()) {
    print('Error: lib directory does not exist');
    return;
  }
  
  print('--- AUDIT REPORT SEARCH ---');
  dir.listSync(recursive: true).forEach((entity) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final fileContent = entity.readAsStringSync();
      // Exclude this audit file itself if it resides in lib
      if (entity.path.contains('search_audit.dart')) return;
      
      final lines = fileContent.split('\n');
      for (int i = 0; i < lines.length; i++) {
        final line = lines[i];
        for (final term in terms) {
          if (line.contains(term)) {
            print('${entity.path}:${i + 1} | term: $term | content: ${line.trim()}');
          }
        }
      }
    }
  });
}
