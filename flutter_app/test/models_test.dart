import 'package:flutter_test/flutter_test.dart';
import 'package:speed_backup/src/models.dart';

void main() {
  group('BackupTask.fromMap', () {
    test('maps persisted progress into a running task', () {
      final task = BackupTask.fromMap(const {
        'event': 'progress',
        'command': 'backup',
        'message': '处理中',
        'progress': 0.4,
      });

      expect(task.status, BackupTaskStatus.running);
      expect(task.isActive, isTrue);
      expect(task.progress, 0.4);
    });

    test('clamps invalid progress and restores terminal state', () {
      final task = BackupTask.fromMap(const {
        'event': 'completed',
        'command': 'restore',
        'message': '完成',
        'progress': 4,
      });

      expect(task.status, BackupTaskStatus.completed);
      expect(task.isActive, isFalse);
      expect(task.progress, 1);
    });

    test('unknown events are idle', () {
      expect(
        BackupTask.fromMap(const {'event': 'future-event'}).status,
        BackupTaskStatus.idle,
      );
    });
  });

  test('RemoteConfig defaults are secure and streaming-friendly', () {
    final config = RemoteConfig.fromMap(const {});
    expect(config.type, isEmpty);
    expect(config.hasPassword, isFalse);
    expect(config.stream, isTrue);
    expect(config.keepLocal, isFalse);
  });

  test('EngineSettings serializes every engine preference', () {
    final settings = EngineSettings.fromMap(const {
      'backupMode': false,
      'userData': false,
      'obbData': false,
      'media': true,
      'recoveryMode': true,
      'mediaRecovery': true,
      'ignoreRunning': true,
    });

    expect(settings.backupMode, isFalse);
    expect(settings.userData, isFalse);
    expect(settings.obbData, isFalse);
    expect(settings.media, isTrue);
    expect(settings.recoveryMode, isTrue);
    expect(settings.mediaRecovery, isTrue);
    expect(settings.ignoreRunning, isTrue);
    expect(settings.toMap(), {
      'backupMode': false,
      'userData': false,
      'obbData': false,
      'media': true,
      'recoveryMode': true,
      'mediaRecovery': true,
      'ignoreRunning': true,
    });
  });
}
