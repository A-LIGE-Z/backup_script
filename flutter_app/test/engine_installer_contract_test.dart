import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('engine installer normalizes Android shell text assets', () async {
    final source = await File(
      'android/app/src/main/kotlin/com/aligez/speed_backup/EngineInstaller.kt',
    ).readAsString();

    expect(source, contains('.replace("\\r\\n", "\\n")'));
    expect(source, contains('.replace(\'\\r\', \'\\n\')'));
    expect(source, contains('TEXT_EXTENSIONS'));
    expect(source, contains('INSTALLER_FORMAT_VERSION'));
    expect(source, contains('private const val INSTALLER_FORMAT_VERSION = 3'));
  });
}
