import 'package:flutter/material.dart';

import '../app.dart';
import 'tasks_screen.dart';

class RestoreScreen extends StatefulWidget {
  const RestoreScreen({super.key});

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  String source = 'local';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppScope.of(context).refreshBackups();
    });
  }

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
            Text('恢复', style: Theme.of(context).textTheme.displaySmall),
            const SizedBox(height: 42),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'local',
                  icon: Icon(Icons.phone_android),
                  label: Text('本地'),
                ),
                ButtonSegment(
                  value: 'cloud',
                  icon: Icon(Icons.cloud_outlined),
                  label: Text('云端'),
                ),
              ],
              selected: {source},
              showSelectedIcon: false,
              onSelectionChanged: (value) =>
                  setState(() => source = value.first),
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size.fromHeight(56)),
              ),
            ),
            const SizedBox(height: 36),
            Row(
              children: [
                Text(
                  source == 'local' ? '可用备份' : '远程备份',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                IconButton(
                  tooltip: '重新扫描',
                  onPressed: source == 'local' && !controller.loadingBackups
                      ? controller.refreshBackups
                      : null,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (source == 'cloud')
              const _EmptyRestoreState(
                icon: Icons.cloud_off_outlined,
                title: '尚未配置远程存储',
                message: '请先在设置中配置 WebDAV 或 SMB。',
              )
            else if (controller.loadingBackups)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 72),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (controller.backups.isEmpty)
              const _EmptyRestoreState(
                icon: Icons.inventory_2_outlined,
                title: '没有找到完整备份',
                message: '当前备份目录中没有可恢复的应用备份。',
              )
            else
              ...controller.backups.map(
                (backupId) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: ListTile(
                      minTileHeight: 88,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      leading: const Icon(Icons.inventory_2_outlined, size: 30),
                      title: Text(
                        backupId,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: const Text('应用、数据与备份元信息'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: controller.task.isActive
                          ? null
                          : () => _confirmRestore(context, backupId),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRestore(BuildContext context, String backupId) async {
    final controller = AppScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.restore),
        title: const Text('开始恢复？'),
        content: Text('将从 $backupId 恢复应用和数据。恢复会停止相关应用，并可能覆盖设备上的现有数据。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('开始恢复'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.startRestore(backupId);
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TasksScreen()));
  }
}

class _EmptyRestoreState extends StatelessWidget {
  const _EmptyRestoreState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    borderRadius: BorderRadius.circular(28),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 48),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
