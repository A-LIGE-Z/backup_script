enum RootStatus { checking, granted, denied, unavailable }

enum BackupTaskStatus { idle, queued, running, completed, failed, cancelled }

class RemoteConfig {
  const RemoteConfig({
    this.type = '',
    this.url = '',
    this.username = '',
    this.hasPassword = false,
    this.stream = true,
    this.keepLocal = false,
  });

  factory RemoteConfig.fromMap(Map<Object?, Object?> map) => RemoteConfig(
    type: map['type'] as String? ?? '',
    url: map['url'] as String? ?? '',
    username: map['username'] as String? ?? '',
    hasPassword: map['hasPassword'] as bool? ?? false,
    stream: map['stream'] as bool? ?? true,
    keepLocal: map['keepLocal'] as bool? ?? false,
  );

  final String type;
  final String url;
  final String username;
  final bool hasPassword;
  final bool stream;
  final bool keepLocal;
}

class EngineSettings {
  const EngineSettings({
    this.backupMode = true,
    this.userData = true,
    this.obbData = true,
    this.media = false,
    this.recoveryMode = false,
    this.mediaRecovery = false,
    this.ignoreRunning = false,
  });

  factory EngineSettings.fromMap(Map<Object?, Object?> map) => EngineSettings(
    backupMode: map['backupMode'] as bool? ?? true,
    userData: map['userData'] as bool? ?? true,
    obbData: map['obbData'] as bool? ?? true,
    media: map['media'] as bool? ?? false,
    recoveryMode: map['recoveryMode'] as bool? ?? false,
    mediaRecovery: map['mediaRecovery'] as bool? ?? false,
    ignoreRunning: map['ignoreRunning'] as bool? ?? false,
  );

  final bool backupMode;
  final bool userData;
  final bool obbData;
  final bool media;
  final bool recoveryMode;
  final bool mediaRecovery;
  final bool ignoreRunning;

  EngineSettings copyWith({
    bool? backupMode,
    bool? userData,
    bool? obbData,
    bool? media,
    bool? recoveryMode,
    bool? mediaRecovery,
    bool? ignoreRunning,
  }) => EngineSettings(
    backupMode: backupMode ?? this.backupMode,
    userData: userData ?? this.userData,
    obbData: obbData ?? this.obbData,
    media: media ?? this.media,
    recoveryMode: recoveryMode ?? this.recoveryMode,
    mediaRecovery: mediaRecovery ?? this.mediaRecovery,
    ignoreRunning: ignoreRunning ?? this.ignoreRunning,
  );

  Map<String, bool> toMap() => {
    'backupMode': backupMode,
    'userData': userData,
    'obbData': obbData,
    'media': media,
    'recoveryMode': recoveryMode,
    'mediaRecovery': mediaRecovery,
    'ignoreRunning': ignoreRunning,
  };
}

class EnvironmentSnapshot {
  const EnvironmentSnapshot({
    required this.sdkInt,
    required this.rootStatus,
    required this.supported,
    required this.engineVersion,
    required this.outputPath,
  });

  factory EnvironmentSnapshot.fromMap(Map<Object?, Object?> map) {
    final root = switch (map['rootStatus']) {
      'granted' => RootStatus.granted,
      'denied' => RootStatus.denied,
      _ => RootStatus.unavailable,
    };
    return EnvironmentSnapshot(
      sdkInt: map['sdkInt'] as int? ?? 0,
      rootStatus: root,
      supported: map['supported'] as bool? ?? false,
      engineVersion: map['engineVersion'] as String? ?? '未知',
      outputPath:
          map['outputPath'] as String? ?? '/storage/emulated/0/SpeedBackup',
    );
  }

  final int sdkInt;
  final RootStatus rootStatus;
  final bool supported;
  final String engineVersion;
  final String outputPath;
}

class InstalledApp {
  const InstalledApp({required this.packageName, required this.label});

  factory InstalledApp.fromMap(Map<Object?, Object?> map) => InstalledApp(
    packageName: map['packageName'] as String? ?? '',
    label: map['label'] as String? ?? map['packageName'] as String? ?? '',
  );

  final String packageName;
  final String label;
}

class BackupTask {
  const BackupTask({
    this.command = '',
    this.status = BackupTaskStatus.idle,
    this.message = '暂无任务',
    this.progress,
  });

  final String command;
  final BackupTaskStatus status;
  final String message;
  final double? progress;

  factory BackupTask.fromMap(Map<Object?, Object?> map) {
    final status = switch (map['event']) {
      'queued' => BackupTaskStatus.queued,
      'started' || 'progress' => BackupTaskStatus.running,
      'completed' => BackupTaskStatus.completed,
      'failed' => BackupTaskStatus.failed,
      'cancelled' => BackupTaskStatus.cancelled,
      _ => BackupTaskStatus.idle,
    };
    final rawProgress = map['progress'];
    return BackupTask(
      command: map['command'] as String? ?? '',
      status: status,
      message: map['message'] as String? ?? '暂无任务',
      progress: rawProgress is num
          ? rawProgress.toDouble().clamp(0.0, 1.0)
          : null,
    );
  }

  bool get isActive =>
      status == BackupTaskStatus.queued || status == BackupTaskStatus.running;
}
