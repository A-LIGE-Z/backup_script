import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speed_backup/src/app.dart';
import 'package:speed_backup/src/models.dart';
import 'package:speed_backup/src/platform/backup_platform.dart';

void main() {
  testWidgets('home matches the backup manager information hierarchy', (
    tester,
  ) async {
    setPhoneViewport(tester);
    final platform = FakeBackupPlatform();
    await tester.pumpWidget(SpeedBackupApp(platform: platform));
    await tester.pumpAndSettle();

    expect(find.text('SpeedBackup'), findsOneWidget);
    expect(find.text('概览'), findsOneWidget);
    expect(find.text('快捷操作'), findsOneWidget);
    expect(find.text('备份应用'), findsOneWidget);
    expect(find.text('备份文件'), findsOneWidget);
    expect(find.text('备份更新应用'), findsOneWidget);
    expect(find.text('备份 Wi-Fi'), findsOneWidget);
    expect(find.text('远端存储'), findsOneWidget);
    expect(find.text('恢复'), findsOneWidget);
  });

  testWidgets('remote quick action opens the configured storage screen', (
    tester,
  ) async {
    setPhoneViewport(tester);
    await tester.pumpWidget(SpeedBackupApp(platform: FakeBackupPlatform()));
    await tester.pumpAndSettle();

    final remote = find.byKey(const ValueKey('remote-action'));
    await tester.ensureVisible(remote);
    await tester.tap(remote);
    await tester.pumpAndSettle();

    expect(find.text('远程存储'), findsOneWidget);
    expect(find.text('WebDAV'), findsOneWidget);
    expect(find.text('SMB'), findsOneWidget);
  });

  testWidgets('backup apps opens the selectable application list', (
    tester,
  ) async {
    setPhoneViewport(tester);
    final platform = FakeBackupPlatform();
    await tester.pumpWidget(SpeedBackupApp(platform: platform));
    await tester.pumpAndSettle();

    final backupApps = find.byKey(const ValueKey('backup-apps-action'));
    await tester.ensureVisible(backupApps);
    await tester.tap(backupApps);
    await tester.pumpAndSettle();

    expect(find.textContaining('选择应用'), findsWidgets);
    expect(find.text('示例应用'), findsOneWidget);
    expect(find.text('com.example.app'), findsOneWidget);
    expect(find.textContaining('继续（1）'), findsOneWidget);
  });

  testWidgets('task event is reflected in the task page', (tester) async {
    setPhoneViewport(tester);
    final platform = FakeBackupPlatform();
    await tester.pumpWidget(SpeedBackupApp(platform: platform));
    await tester.pumpAndSettle();

    platform.emit({
      'event': 'started',
      'command': 'backup',
      'message': '正在备份示例应用',
    });
    await tester.pumpAndSettle();
    final appContext = tester.element(find.text('SpeedBackup'));
    expect(AppScope.of(appContext).task.message, '正在备份示例应用');

    final history = find.byKey(const ValueKey('tasks-action'));
    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -1600),
    );
    await tester.pumpAndSettle();
    await tester.tap(history);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('正在备份示例应用'), findsOneWidget);
    expect(find.text('停止任务'), findsOneWidget);
  });

  testWidgets('backup settings persist engine options', (tester) async {
    setPhoneViewport(tester);
    final platform = FakeBackupPlatform();
    await tester.pumpWidget(SpeedBackupApp(platform: platform));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('备份设置'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('自定义媒体文件'));
    await tester.tap(find.text('保存设置'));
    await tester.pumpAndSettle();

    expect(platform.savedEngineSettings?.media, isTrue);
  });

  testWidgets('home remains usable on a small phone with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(640, 1280);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(SpeedBackupApp(platform: FakeBackupPlatform()));
    await tester.pumpAndSettle();

    expect(find.text('SpeedBackup'), findsOneWidget);
    expect(find.byKey(const ValueKey('backup-apps-action')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home remains usable in phone landscape', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(1600, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(SpeedBackupApp(platform: FakeBackupPlatform()));
    await tester.pumpAndSettle();

    expect(find.text('概览'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('root denial provides an explicit recovery action', (
    tester,
  ) async {
    setPhoneViewport(tester);
    final platform = FakeBackupPlatform(
      environment: const EnvironmentSnapshot(
        sdkInt: 37,
        rootStatus: RootStatus.denied,
        supported: true,
        engineVersion: 'test',
        outputPath: '/storage/emulated/0/SpeedBackup',
      ),
    );

    await tester.pumpWidget(SpeedBackupApp(platform: platform));
    await tester.pumpAndSettle();

    expect(find.textContaining('Magisk'), findsOneWidget);
    expect(find.text('重新检查'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home renders with the dark Material theme', (tester) async {
    setPhoneViewport(tester);
    await tester.pumpWidget(SpeedBackupApp(platform: FakeBackupPlatform()));
    await tester.pumpAndSettle();

    final context = tester.element(find.text('SpeedBackup'));
    AppScope.of(context).setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();

    expect(Theme.of(context).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });
}

void setPhoneViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(1080, 2400);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

class FakeBackupPlatform implements BackupPlatform {
  FakeBackupPlatform({this.environment = defaultEnvironment});

  static const defaultEnvironment = EnvironmentSnapshot(
    sdkInt: 37,
    rootStatus: RootStatus.granted,
    supported: true,
    engineVersion: 'test',
    outputPath: '/storage/emulated/0/SpeedBackup',
  );

  final _events = StreamController<Map<Object?, Object?>>.broadcast(sync: true);
  final EnvironmentSnapshot environment;
  EngineSettings? savedEngineSettings;

  void emit(Map<Object?, Object?> event) => _events.add(event);

  @override
  Stream<Map<Object?, Object?>> get events => _events.stream;

  @override
  Future<void> cancelTask() async {}

  @override
  Future<EnvironmentSnapshot> getEnvironment() async => environment;

  @override
  Future<BackupTask> getTaskSnapshot() async => const BackupTask();

  @override
  Future<RemoteConfig> getRemoteConfig() async => const RemoteConfig();

  @override
  Future<EngineSettings> getEngineSettings() async => const EngineSettings();

  @override
  Future<void> saveEngineSettings(EngineSettings settings) async {
    savedEngineSettings = settings;
  }

  @override
  Future<void> saveRemoteConfig({
    required String type,
    required String url,
    required String username,
    required String? password,
    required bool stream,
    required bool keepLocal,
  }) async {}

  @override
  Future<List<InstalledApp>> listApps() async => const [
    InstalledApp(packageName: 'com.example.app', label: '示例应用'),
  ];

  @override
  Future<List<String>> listBackups() async => const [];

  @override
  Future<void> saveAppSelection(List<String> packageNames) async {}

  @override
  Future<String?> pickBackupDirectory() async => null;

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<void> startTask(String command) async {}

  @override
  Future<void> startRestore(String backupId) async {}
}
