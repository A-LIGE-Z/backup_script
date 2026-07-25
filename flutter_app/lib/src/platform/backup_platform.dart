import 'dart:async';

import 'package:flutter/services.dart';

import '../models.dart';

abstract interface class BackupPlatform {
  Future<EnvironmentSnapshot> getEnvironment();
  Future<BackupTask> getTaskSnapshot();
  Future<RemoteConfig> getRemoteConfig();
  Future<EngineSettings> getEngineSettings();
  Future<void> saveEngineSettings(EngineSettings settings);
  Future<void> saveRemoteConfig({
    required String type,
    required String url,
    required String username,
    required String? password,
    required bool stream,
    required bool keepLocal,
  });
  Future<List<InstalledApp>> listApps();
  Future<List<String>> listBackups();
  Future<void> saveAppSelection(List<String> packageNames);
  Future<String?> pickBackupDirectory();
  Future<bool> requestNotificationPermission();
  Future<void> startTask(String command);
  Future<void> startRestore(String backupId);
  Future<void> cancelTask();
  Stream<Map<Object?, Object?>> get events;
}

class MethodChannelBackupPlatform implements BackupPlatform {
  static const _methods = MethodChannel('com.aligez.speed_backup/control');
  static const _eventChannel = EventChannel('com.aligez.speed_backup/events');

  Stream<Map<Object?, Object?>>? _events;

  @override
  Future<EnvironmentSnapshot> getEnvironment() async {
    final value = await _methods.invokeMapMethod<Object?, Object?>(
      'getEnvironment',
    );
    return EnvironmentSnapshot.fromMap(value ?? const {});
  }

  @override
  Future<BackupTask> getTaskSnapshot() async {
    final value = await _methods.invokeMapMethod<Object?, Object?>(
      'getTaskSnapshot',
    );
    return BackupTask.fromMap(value ?? const {});
  }

  @override
  Future<RemoteConfig> getRemoteConfig() async {
    final value = await _methods.invokeMapMethod<Object?, Object?>(
      'getRemoteConfig',
    );
    return RemoteConfig.fromMap(value ?? const {});
  }

  @override
  Future<EngineSettings> getEngineSettings() async {
    final value = await _methods.invokeMapMethod<Object?, Object?>(
      'getEngineSettings',
    );
    return EngineSettings.fromMap(value ?? const {});
  }

  @override
  Future<void> saveEngineSettings(EngineSettings settings) =>
      _methods.invokeMethod<void>('saveEngineSettings', settings.toMap());

  @override
  Future<void> saveRemoteConfig({
    required String type,
    required String url,
    required String username,
    required String? password,
    required bool stream,
    required bool keepLocal,
  }) => _methods.invokeMethod<void>('saveRemoteConfig', {
    'type': type,
    'url': url,
    'username': username,
    'password': password,
    'stream': stream,
    'keepLocal': keepLocal,
  });

  @override
  Future<List<InstalledApp>> listApps() async {
    final value = await _methods.invokeListMethod<Object?>('listApps');
    return (value ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(InstalledApp.fromMap)
        .where((app) => app.packageName.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Future<List<String>> listBackups() async =>
      (await _methods.invokeListMethod<String>('listBackups') ?? const []);

  @override
  Future<void> saveAppSelection(List<String> packageNames) => _methods
      .invokeMethod<void>('saveAppSelection', {'packages': packageNames});

  @override
  Future<String?> pickBackupDirectory() =>
      _methods.invokeMethod<String>('pickBackupDirectory');

  @override
  Future<bool> requestNotificationPermission() async =>
      await _methods.invokeMethod<bool>('requestNotificationPermission') ??
      false;

  @override
  Future<void> startTask(String command) =>
      _methods.invokeMethod<void>('startTask', {'command': command});

  @override
  Future<void> startRestore(String backupId) => _methods.invokeMethod<void>(
    'startTask',
    {'command': 'restore', 'backupId': backupId},
  );

  @override
  Future<void> cancelTask() => _methods.invokeMethod<void>('cancelTask');

  @override
  Stream<Map<Object?, Object?>> get events => _events ??= _eventChannel
      .receiveBroadcastStream()
      .where((event) => event is Map)
      .cast<Map<Object?, Object?>>()
      .asBroadcastStream();
}
