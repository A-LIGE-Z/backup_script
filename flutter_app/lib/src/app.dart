import 'package:flutter/material.dart';

import 'app_controller.dart';
import 'platform/backup_platform.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

class SpeedBackupApp extends StatefulWidget {
  const SpeedBackupApp({super.key, required this.platform});

  final BackupPlatform platform;

  @override
  State<SpeedBackupApp> createState() => _SpeedBackupAppState();
}

class _SpeedBackupAppState extends State<SpeedBackupApp> {
  late final AppController controller;

  @override
  void initState() {
    super.initState();
    controller = AppController(widget.platform)..initialize();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => AppScope(
      controller: controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SpeedBackup',
        theme: SpeedBackupTheme.light(),
        darkTheme: SpeedBackupTheme.dark(),
        themeMode: controller.themeMode,
        home: const HomeScreen(),
      ),
    ),
  );
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope was not found');
    return scope!.notifier!;
  }
}
