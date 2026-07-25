import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android root launcher supports Magisk and AOSP su syntax', () async {
    final rootShell = await File(
      'android/app/src/main/kotlin/com/aligez/speed_backup/RootShell.kt',
    ).readAsString();
    final taskService = await File(
      'android/app/src/main/kotlin/com/aligez/speed_backup/BackupTaskService.kt',
    ).readAsString();

    expect(rootShell, contains('ProcessBuilder("su", "-c", command)'));
    expect(
      rootShell,
      contains('ProcessBuilder("su", "0", "sh", "-c", command)'),
    );
    expect(taskService, contains('RootShell.start(shellCommand, engineDir)'));
    expect(
      taskService,
      isNot(contains('ProcessBuilder("su", "-c", shellCommand)')),
    );
  });
}
