import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';
import '../widgets/page_frame.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final task = controller.task;
    return PageFrame(
      title: '任务',
      subtitle: '查看当前任务状态和引擎输出',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(_statusIcon(task.status), size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.message,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (task.command.isNotEmpty) Text(task.command),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (task.isActive || task.progress != null) ...[
                    const SizedBox(height: 20),
                    LinearProgressIndicator(value: task.progress),
                  ],
                  if (task.isActive) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: controller.cancelTask,
                      icon: const Icon(Icons.stop),
                      label: const Text('停止任务'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('运行日志'),
          Container(
            constraints: const BoxConstraints(minHeight: 240, maxHeight: 520),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: controller.logs.isEmpty
                ? const Center(child: Text('任务开始后，日志会显示在这里'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: controller.logs.length,
                    itemBuilder: (context, index) => SelectableText(
                      controller.logs[index],
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                        height: 1.5,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

IconData _statusIcon(BackupTaskStatus status) => switch (status) {
  BackupTaskStatus.queued => Icons.schedule,
  BackupTaskStatus.running => Icons.sync,
  BackupTaskStatus.completed => Icons.check_circle_outline,
  BackupTaskStatus.failed => Icons.error_outline,
  BackupTaskStatus.cancelled => Icons.cancel_outlined,
  BackupTaskStatus.idle => Icons.inbox_outlined,
};
