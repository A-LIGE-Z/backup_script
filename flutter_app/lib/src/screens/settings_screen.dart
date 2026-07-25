import 'package:flutter/material.dart';

import '../app.dart';
import 'engine_settings_screen.dart';
import 'remote_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: '返回',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
              ),
            ),
            const SizedBox(height: 38),
            Text('设置', style: Theme.of(context).textTheme.displaySmall),
            const SizedBox(height: 48),
            _SettingsRow(
              icon: Icons.manage_history,
              title: '备份设置',
              subtitle: '应用数据、OBB 与自定义媒体文件',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const EngineSettingsScreen(restoreMode: false),
                ),
              ),
            ),
            _SettingsRow(
              icon: Icons.restore,
              title: '恢复设置',
              subtitle: '恢复范围、媒体文件与运行中应用',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EngineSettingsScreen(restoreMode: true),
                ),
              ),
            ),
            const SizedBox(height: 38),
            _SectionLabel('存储'),
            _SettingsRow(
              icon: Icons.folder_outlined,
              title: '备份目录',
              subtitle:
                  controller.environment?.outputPath ??
                  '/storage/emulated/0/SpeedBackup',
              onTap: () async {
                final path = await controller.pickBackupDirectory();
                if (!context.mounted || path == null) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('备份目录已更新为 $path')));
              },
            ),
            _SettingsRow(
              icon: Icons.cloud_outlined,
              title: '远端存储',
              subtitle: 'WebDAV 或 SMB',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RemoteSettingsScreen(),
                ),
              ),
            ),
            const SizedBox(height: 38),
            _SectionLabel('外观'),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              secondary: const Icon(Icons.palette_outlined),
              title: const Text('跟随系统主题'),
              subtitle: const Text('自动使用浅色或深色外观'),
              value: controller.themeMode == ThemeMode.system,
              onChanged: (value) => controller.setThemeMode(
                value ? ThemeMode.system : ThemeMode.light,
              ),
            ),
            ListTile(
              minTileHeight: 72,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              leading: const Icon(Icons.dark_mode_outlined),
              title: const Text('深色主题'),
              subtitle: const Text('手动选择应用外观'),
              trailing: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.light, label: Text('浅色')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('深色')),
                ],
                selected: {
                  controller.themeMode == ThemeMode.dark
                      ? ThemeMode.dark
                      : ThemeMode.light,
                },
                showSelectedIcon: false,
                onSelectionChanged: controller.themeMode == ThemeMode.system
                    ? null
                    : (value) => controller.setThemeMode(value.first),
              ),
            ),
            const SizedBox(height: 38),
            _SectionLabel('关于'),
            const ListTile(
              minTileHeight: 72,
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
              leading: Icon(Icons.info_outline),
              title: Text('SpeedBackup 1.0.0'),
              subtitle: Text('GPL-3.0 · Android 15–17 · arm64-v8a'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    child: Text(
      label,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 80,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    leading: Icon(icon, size: 30),
    title: Text(title, style: Theme.of(context).textTheme.titleLarge),
    subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
