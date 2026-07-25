import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String bridge;
  late String tools;

  setUpAll(() async {
    bridge = await File('../app_bridge.sh').readAsString();
    tools = await File('../tools/tools.sh').readAsString();
  });

  test('bridge exposes the fixed application command set', () {
    for (final command in const [
      'backup',
      'backup-updated',
      'backup-media',
      'backup-wifi',
      'stats',
      'remote-test',
      'restore',
    ]) {
      expect(bridge, contains(command));
    }
    expect(bridge, contains(r'case "$command_name" in'));
    expect(bridge, isNot(contains(r'eval "$command_name"')));
  });

  test('restore accepts an identifier rather than an arbitrary path', () {
    expect(bridge, contains('Backup_zstd_[0-9]*|Backup_tar_[0-9]*'));
    expect(bridge, contains('*[!A-Za-z0-9._-]*'));
    expect(bridge, contains('restore_settings.conf'));
    expect(bridge, contains('tools/tools.sh'));
    expect(bridge, contains('appList.txt'));
  });

  test('machine events retain the versioned prefix', () {
    expect(bridge, contains("SB_EVENT\\t"));
    expect(bridge, contains(r'"version":1'));
  });

  test('API mode returns from the legacy interactive menu', () {
    expect(bridge, contains('SPEEDBACKUP_NONINTERACTIVE=1'));
    expect(bridge, contains('user=0'));
    expect(
      tools,
      contains(
        r'SPEEDBACKUP_API_MODE:-0} = 1 && ${SPEEDBACKUP_ENTRY_MODE:-} = api',
      ),
    );
    expect(tools, contains('SPEEDBACKUP_NONINTERACTIVE'));
    expect(tools, contains('SPEEDBACKUP_ENTRY_MODE:-} = api'));
    expect(tools, contains('return 0 2>/dev/null || exit 0'));
  });
}
