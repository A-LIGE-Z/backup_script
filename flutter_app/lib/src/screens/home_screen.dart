import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'apps_screen.dart';
import 'remote_settings_screen.dart';
import 'restore_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final environment = controller.environment;
    final horizontal = MediaQuery.sizeOf(context).width >= 700 ? 32.0 : 20.0;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: controller.refreshEnvironment,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(horizontal, 28, horizontal, 16),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Text(
                              'SpeedBackup',
                              style: Theme.of(context).textTheme.headlineLarge,
                            ),
                            Chip(
                              label: const Text('1.0.0'),
                              side: BorderSide.none,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: '设置',
                        onPressed: () => _open(context, const SettingsScreen()),
                        icon: const Icon(Icons.settings_outlined),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(horizontal, 40, horizontal, 0),
                sliver: SliverToBoxAdapter(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '概览',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        _OverviewPanel(
                          environment: environment,
                          loading: controller.loadingEnvironment,
                          onRetry: controller.refreshEnvironment,
                        ),
                        const SizedBox(height: 14),
                        _StoragePanel(environment: environment),
                        if (controller.errorMessage != null) ...[
                          const SizedBox(height: 14),
                          _InlineError(controller.errorMessage!),
                        ],
                        const SizedBox(height: 36),
                        Text(
                          '快捷操作',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth >= 560 ? 2 : 1;
                            const gap = 14.0;
                            final itemWidth =
                                (constraints.maxWidth - gap * (columns - 1)) /
                                columns;
                            return Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                _QuickAction(
                                  actionKey: const ValueKey(
                                    'backup-apps-action',
                                  ),
                                  width: itemWidth,
                                  icon: Icons.manage_history,
                                  label: '备份应用',
                                  tint: const Color(0xFFF6A9C6),
                                  onTap: () async {
                                    if (controller.apps.isEmpty) {
                                      await controller.refreshApps();
                                      if (!context.mounted) return;
                                    }
                                    _open(context, const AppsScreen());
                                  },
                                ),
                                _QuickAction(
                                  width: itemWidth,
                                  icon: Icons.folder_copy_outlined,
                                  label: '备份文件',
                                  tint: const Color(0xFFF1CE4B),
                                  onTap: controller.task.isActive
                                      ? null
                                      : () => controller.startBackup(
                                          command: 'backup-media',
                                        ),
                                ),
                                _QuickAction(
                                  actionKey: const ValueKey(
                                    'backup-updated-action',
                                  ),
                                  width: itemWidth,
                                  icon: Icons.system_update_alt,
                                  label: '备份更新应用',
                                  tint: const Color(0xFFA8D8C8),
                                  onTap: controller.task.isActive
                                      ? null
                                      : () => controller.startBackup(
                                          command: 'backup-updated',
                                        ),
                                ),
                                _QuickAction(
                                  actionKey: const ValueKey(
                                    'backup-wifi-action',
                                  ),
                                  width: itemWidth,
                                  icon: Icons.wifi,
                                  label: '备份 Wi-Fi',
                                  tint: const Color(0xFFAEC8F0),
                                  onTap: controller.task.isActive
                                      ? null
                                      : () => controller.startBackup(
                                          command: 'backup-wifi',
                                        ),
                                ),
                                _QuickAction(
                                  actionKey: const ValueKey('remote-action'),
                                  width: itemWidth,
                                  icon: Icons.cloud_outlined,
                                  label: '远端存储',
                                  trailing: true,
                                  tint: const Color(0xFFE7B0E8),
                                  onTap: () => _open(
                                    context,
                                    const RemoteSettingsScreen(),
                                  ),
                                ),
                                _QuickAction(
                                  width: itemWidth,
                                  icon: Icons.restore,
                                  label: '恢复',
                                  trailing: true,
                                  tint: const Color(0xFFF2B66D),
                                  onTap: () =>
                                      _open(context, const RestoreScreen()),
                                ),
                                _QuickAction(
                                  actionKey: const ValueKey('tasks-action'),
                                  width: itemWidth,
                                  icon: Icons.receipt_long_outlined,
                                  label: '历史记录',
                                  trailing: true,
                                  tint: const Color(0xFFF1A3AB),
                                  onTap: () =>
                                      _open(context, const TasksScreen()),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _OverviewPanel extends StatelessWidget {
  const _OverviewPanel({
    required this.environment,
    required this.loading,
    required this.onRetry,
  });
  final EnvironmentSnapshot? environment;
  final bool loading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final rootGranted = environment?.rootStatus == RootStatus.granted;
    final supported = environment?.supported ?? false;
    final recoveryMessage = !supported
        ? '当前系统不在支持范围，请使用 Android 15、16 或 17。'
        : switch (environment?.rootStatus) {
            RootStatus.denied =>
              '请在 Magisk、KernelSU 或其他 Root 管理器中授权 SpeedBackup。',
            RootStatus.unavailable => '未检测到可用的 su，请先安装并启用 Root 管理器。',
            _ => '',
          };
    return _TonalPanel(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            rootGranted
                ? Icons.verified_user_outlined
                : Icons.gpp_maybe_outlined,
            size: 30,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '运行环境',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  loading
                      ? '正在检查'
                      : rootGranted && supported
                      ? '已就绪'
                      : '需要处理',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Android API ${environment?.sdkInt ?? '—'} · ${rootGranted ? 'Root 已授权' : 'Root 未授权'}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                if (!loading && (!rootGranted || !supported)) ...[
                  const SizedBox(height: 12),
                  Text(recoveryMessage),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('重新检查'),
                  ),
                ],
              ],
            ),
          ),
          if (loading)
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }
}

class _StoragePanel extends StatelessWidget {
  const _StoragePanel({required this.environment});
  final EnvironmentSnapshot? environment;

  @override
  Widget build(BuildContext context) => _TonalPanel(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.folder_outlined, size: 30),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                '备份存储',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('内部存储', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: 0,
          minHeight: 6,
          borderRadius: BorderRadius.circular(6),
        ),
        const SizedBox(height: 10),
        Text(
          environment?.outputPath ?? '/storage/emulated/0/SpeedBackup',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

class _TonalPanel extends StatelessWidget {
  const _TonalPanel({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(28),
    child: Padding(padding: const EdgeInsets.all(22), child: child),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    this.actionKey,
    required this.width,
    required this.icon,
    required this.label,
    required this.tint,
    required this.onTap,
    this.trailing = false,
  });

  final Key? actionKey;
  final double width;
  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback? onTap;
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = Color.lerp(
      Theme.of(context).colorScheme.surface,
      tint,
      dark ? 0.28 : 0.58,
    )!;
    return SizedBox(
      width: width,
      height: 94,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: actionKey,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Color.lerp(background, tint, 0.55),
                  child: Icon(
                    icon,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (trailing) const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.error_outline),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
}
