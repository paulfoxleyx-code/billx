import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GitHub Actions CI workflow enforces all required gates', () {
    final file = File('.github/workflows/ci.yml');
    expect(file.existsSync(), isTrue);

    final content = file.readAsStringSync();
    expect(
      content,
      contains('dart format --output=none --set-exit-if-changed'),
    );
    expect(content, contains('dart analyze'));
    expect(content, contains('flutter test'));
    expect(content, contains('build_runner'));
    expect(content, contains('git diff --exit-code'));
    expect(content, contains('flutter build apk --debug'));
  });
}
