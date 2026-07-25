import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import 'tasks_screen.dart';

class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  String query = '';
  bool selectedOnly = false;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final normalized = query.trim().toLowerCase();
    final filtered = controller.apps
        .where(
          (app) =>
              (!selectedOnly ||
                  controller.selectedPackages.contains(app.packageName)) &&
              (normalized.isEmpty ||
                  app.label.toLowerCase().contains(normalized) ||
                  app.packageName.toLowerCase().contains(normalized)),
        )
        .toList(growable: false);
    final horizontal = MediaQuery.sizeOf(context).width >= 700 ? 32.0 : 20.0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              title: Text(
                '选择应用\n${controller.selectedPackages.length}/${controller.apps.length}',
              ),
              actions: [
                IconButton(
                  tooltip: selectedOnly ? '显示全部应用' : '只显示已选择应用',
                  onPressed: () => setState(() => selectedOnly = !selectedOnly),
                  icon: Icon(
                    selectedOnly ? Icons.filter_alt : Icons.filter_alt_outlined,
                  ),
                ),
                IconButton(
                  tooltip: '全部选择或取消',
                  onPressed: controller.apps.isEmpty
                      ? null
                      : () => controller.selectAll(
                          controller.selectedPackages.length !=
                              controller.apps.length,
                        ),
                  icon: const Icon(Icons.playlist_add_check),
                ),
                PopupMenuButton<String>(
                  tooltip: '更多操作',
                  onSelected: (value) {
                    if (value == 'refresh') controller.refreshApps();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'refresh', child: Text('重新读取应用')),
                  ],
                ),
                const SizedBox(width: 8),
              ],
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 4, horizontal, 18),
              sliver: SliverToBoxAdapter(
                child: TextField(
                  onChanged: (value) => setState(() => query = value),
                  decoration: InputDecoration(
                    hintText: '搜索名称或包名…',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(32),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(32),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 10),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Text(
                      '主用户',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text('${filtered.length} 个应用'),
                  ],
                ),
              ),
            ),
            if (controller.loadingApps)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.apps_outlined, size: 48),
                      const SizedBox(height: 12),
                      Text(controller.apps.isEmpty ? '尚未读取应用' : '没有符合条件的应用'),
                      if (controller.apps.isEmpty) ...[
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: controller.refreshApps,
                          icon: const Icon(Icons.refresh),
                          label: const Text('读取应用'),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 110),
                sliver: SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => _AppRow(
                    app: filtered[index],
                    selected: controller.selectedPackages.contains(
                      filtered[index].packageName,
                    ),
                    onChanged: () =>
                        controller.togglePackage(filtered[index].packageName),
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton.icon(
          onPressed:
              controller.selectedPackages.isEmpty || controller.task.isActive
              ? null
              : () => _continue(context),
          icon: const Icon(Icons.chevron_right),
          label: Text('继续（${controller.selectedPackages.length}）'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(64),
            shape: const StadiumBorder(),
          ),
        ),
      ),
    );
  }

  Future<void> _continue(BuildContext context) async {
    final controller = AppScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.backup_outlined),
        title: const Text('开始备份应用？'),
        content: Text(
          '将备份已选择的 ${controller.selectedPackages.length} 个应用。请确认设备电量与存储空间充足。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('开始备份'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.startBackup();
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TasksScreen()));
  }
}

class _AppRow extends StatelessWidget {
  const _AppRow({
    required this.app,
    required this.selected,
    required this.onChanged,
  });

  final InstalledApp app;
  final bool selected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    checked: selected,
    label: '${app.label}，${selected ? '已选择' : '未选择'}',
    child: InkWell(
      onTap: onChanged,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Text(
                app.label.isEmpty
                    ? '?'
                    : app.label.characters.first.toUpperCase(),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    app.packageName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.tertiary,
              semanticLabel: '支持完整备份',
            ),
            const SizedBox(width: 12),
            const SizedBox(height: 48, child: VerticalDivider()),
            Checkbox(value: selected, onChanged: (_) => onChanged()),
          ],
        ),
      ),
    ),
  );
}
