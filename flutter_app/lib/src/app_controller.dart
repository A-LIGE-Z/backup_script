import 'dart:async';

import 'package:flutter/material.dart';

import 'models.dart';
import 'platform/backup_platform.dart';

class AppController extends ChangeNotifier {
  AppController(this._platform);

  final BackupPlatform _platform;
  StreamSubscription<Map<Object?, Object?>>? _eventSubscription;

  EnvironmentSnapshot? environment;
  List<InstalledApp> apps = const [];
  final Set<String> selectedPackages = {};
  final List<String> logs = [];
  BackupTask task = const BackupTask();
  ThemeMode themeMode = ThemeMode.system;
  RemoteConfig remoteConfig = const RemoteConfig();
  EngineSettings engineSettings = const EngineSettings();
  bool loadingEnvironment = true;
  bool loadingApps = false;
  bool loadingBackups = false;
  List<String> backups = const [];
  String? errorMessage;

  Future<void> initialize() async {
    _eventSubscription = _platform.events.listen(
      _handleEvent,
      onError: (Object error) {
        logs.add('事件通道异常：$error');
        notifyListeners();
      },
    );
    task = await _platform.getTaskSnapshot();
    remoteConfig = await _platform.getRemoteConfig();
    engineSettings = await _platform.getEngineSettings();
    await refreshEnvironment();
  }

  Future<void> refreshEnvironment() async {
    loadingEnvironment = true;
    errorMessage = null;
    notifyListeners();
    try {
      environment = await _platform.getEnvironment();
    } catch (error) {
      errorMessage = '环境检查失败：$error';
    } finally {
      loadingEnvironment = false;
      notifyListeners();
    }
  }

  Future<void> refreshApps() async {
    loadingApps = true;
    errorMessage = null;
    notifyListeners();
    try {
      apps = await _platform.listApps();
      selectedPackages
        ..clear()
        ..addAll(apps.map((app) => app.packageName));
    } catch (error) {
      errorMessage = '读取应用失败：$error';
    } finally {
      loadingApps = false;
      notifyListeners();
    }
  }

  Future<void> refreshBackups() async {
    loadingBackups = true;
    notifyListeners();
    try {
      backups = await _platform.listBackups();
    } catch (error) {
      errorMessage = '读取备份失败：$error';
    } finally {
      loadingBackups = false;
      notifyListeners();
    }
  }

  Future<void> startRestore(String backupId) async {
    if (task.isActive) return;
    task = BackupTask(
      command: 'restore',
      status: BackupTaskStatus.queued,
      message: '正在提交恢复任务',
    );
    notifyListeners();
    try {
      await _platform.requestNotificationPermission();
      await _platform.startRestore(backupId);
    } catch (error) {
      task = const BackupTask(
        command: 'restore',
        status: BackupTaskStatus.failed,
        message: '恢复任务启动失败',
      );
      errorMessage = '恢复任务启动失败：$error';
      notifyListeners();
    }
  }

  Future<bool> saveRemoteConfig({
    required String type,
    required String url,
    required String username,
    required String? password,
    required bool stream,
    required bool keepLocal,
  }) async {
    try {
      await _platform.saveRemoteConfig(
        type: type,
        url: url,
        username: username,
        password: password,
        stream: stream,
        keepLocal: keepLocal,
      );
      remoteConfig = await _platform.getRemoteConfig();
      notifyListeners();
      return true;
    } catch (error) {
      errorMessage = '保存远程配置失败：$error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveEngineSettings(EngineSettings settings) async {
    try {
      await _platform.saveEngineSettings(settings);
      engineSettings = settings;
      notifyListeners();
      return true;
    } catch (error) {
      errorMessage = '保存备份设置失败：$error';
      notifyListeners();
      return false;
    }
  }

  Future<void> testRemoteConnection() async {
    if (task.isActive) return;
    task = const BackupTask(
      command: 'remote-test',
      status: BackupTaskStatus.queued,
      message: '正在提交连接测试',
    );
    notifyListeners();
    try {
      await _platform.requestNotificationPermission();
      await _platform.startTask('remote-test');
    } catch (error) {
      task = const BackupTask(
        command: 'remote-test',
        status: BackupTaskStatus.failed,
        message: '连接测试启动失败',
      );
      errorMessage = '连接测试启动失败：$error';
      notifyListeners();
    }
  }

  void togglePackage(String packageName) {
    if (!selectedPackages.remove(packageName)) {
      selectedPackages.add(packageName);
    }
    notifyListeners();
  }

  void selectAll(bool selected) {
    selectedPackages.clear();
    if (selected) selectedPackages.addAll(apps.map((app) => app.packageName));
    notifyListeners();
  }

  Future<void> startBackup({String command = 'backup'}) async {
    if (task.isActive) return;
    errorMessage = null;
    try {
      final notificationsGranted = await _platform
          .requestNotificationPermission();
      if (!notificationsGranted) {
        errorMessage = '通知权限未开启，任务仍会运行，但系统通知可能不可见';
      }
      if (selectedPackages.isNotEmpty) {
        await _platform.saveAppSelection(selectedPackages.toList()..sort());
      }
      task = BackupTask(
        command: command,
        status: BackupTaskStatus.queued,
        message: '正在提交任务',
      );
      notifyListeners();
      await _platform.startTask(command);
    } catch (error) {
      task = BackupTask(
        command: command,
        status: BackupTaskStatus.failed,
        message: '任务启动失败',
      );
      errorMessage = '任务启动失败：$error';
      notifyListeners();
    }
  }

  Future<String?> pickBackupDirectory() async {
    errorMessage = null;
    try {
      final path = await _platform.pickBackupDirectory();
      if (path != null) await refreshEnvironment();
      return path;
    } catch (error) {
      errorMessage = '选择备份目录失败：$error';
      notifyListeners();
      return null;
    }
  }

  Future<void> cancelTask() async {
    try {
      await _platform.cancelTask();
    } catch (error) {
      errorMessage = '取消失败：$error';
      notifyListeners();
    }
  }

  void setThemeMode(ThemeMode value) {
    themeMode = value;
    notifyListeners();
  }

  void _handleEvent(Map<Object?, Object?> event) {
    final type = event['event'] as String? ?? 'log';
    final message = event['message'] as String? ?? '';
    final command = event['command'] as String? ?? task.command;
    switch (type) {
      case 'queued':
        task = BackupTask(
          command: command,
          status: BackupTaskStatus.queued,
          message: message.isEmpty ? '任务已排队' : message,
        );
      case 'started':
        task = BackupTask(
          command: command,
          status: BackupTaskStatus.running,
          message: message.isEmpty ? '任务执行中' : message,
        );
      case 'completed':
        task = BackupTask(
          command: command,
          status: BackupTaskStatus.completed,
          message: message.isEmpty ? '任务已完成' : message,
          progress: 1,
        );
      case 'failed':
        task = BackupTask(
          command: command,
          status: BackupTaskStatus.failed,
          message: message.isEmpty ? '任务执行失败' : message,
        );
      case 'cancelled':
        task = BackupTask(
          command: command,
          status: BackupTaskStatus.cancelled,
          message: message.isEmpty ? '任务已取消' : message,
        );
      case 'progress':
        final raw = event['progress'];
        final progress = raw is num
            ? raw.toDouble().clamp(0.0, 1.0).toDouble()
            : null;
        task = BackupTask(
          command: command,
          status: BackupTaskStatus.running,
          message: message.isEmpty ? task.message : message,
          progress: progress,
        );
      case 'log':
        if (message.isNotEmpty) logs.add(message);
      default:
        if (message.isNotEmpty) logs.add(message);
    }
    if (logs.length > 500) logs.removeRange(0, logs.length - 500);
    notifyListeners();
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    super.dispose();
  }
}
