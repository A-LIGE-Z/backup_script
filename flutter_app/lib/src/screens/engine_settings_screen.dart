import 'package:flutter/material.dart';

import '../app.dart';
import '../models.dart';

class EngineSettingsScreen extends StatefulWidget {
  const EngineSettingsScreen({super.key, required this.restoreMode});

  final bool restoreMode;

  @override
  State<EngineSettingsScreen> createState() => _EngineSettingsScreenState();
}

class _EngineSettingsScreenState extends State<EngineSettingsScreen> {
  late EngineSettings values;
  bool initialized = false;
  bool saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!initialized) {
      values = AppScope.of(context).engineSettings;
      initialized = true;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.restoreMode ? '恢复设置' : '备份设置')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        Text(
          widget.restoreMode ? '恢复范围' : '备份范围',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (!widget.restoreMode) ...[
          _toggle(
            title: '包含应用安装包和数据',
            subtitle: '关闭后只保存应用安装包',
            value: values.backupMode,
            onChanged: (value) =>
                setState(() => values = values.copyWith(backupMode: value)),
          ),
          _toggle(
            title: '应用用户数据',
            subtitle: '保存 /data/data 中的应用数据',
            value: values.userData,
            onChanged: (value) =>
                setState(() => values = values.copyWith(userData: value)),
          ),
          _toggle(
            title: 'OBB 外部数据',
            subtitle: '保存应用的外部扩展数据',
            value: values.obbData,
            onChanged: (value) =>
                setState(() => values = values.copyWith(obbData: value)),
          ),
          _toggle(
            title: '自定义媒体文件',
            subtitle: '按脚本中的 Custom_path 备份媒体目录',
            value: values.media,
            onChanged: (value) =>
                setState(() => values = values.copyWith(media: value)),
          ),
        ] else ...[
          _toggle(
            title: '仅恢复未安装的应用',
            subtitle: '跳过设备上已经安装的应用',
            value: values.recoveryMode,
            onChanged: (value) =>
                setState(() => values = values.copyWith(recoveryMode: value)),
          ),
          _toggle(
            title: '恢复媒体文件',
            subtitle: '同时恢复 Media 目录中的自定义文件',
            value: values.mediaRecovery,
            onChanged: (value) =>
                setState(() => values = values.copyWith(mediaRecovery: value)),
          ),
          _toggle(
            title: '忽略运行中的应用',
            subtitle: '不强制停止当前正在运行的应用',
            value: values.ignoreRunning,
            onChanged: (value) =>
                setState(() => values = values.copyWith(ignoreRunning: value)),
          ),
        ],
        const SizedBox(height: 32),
        FilledButton.icon(
          onPressed: saving ? null : _save,
          icon: saving
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('保存设置'),
        ),
      ],
    ),
  );

  Widget _toggle({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: Text(subtitle),
    value: value,
    onChanged: onChanged,
  );

  Future<void> _save() async {
    setState(() => saving = true);
    final ok = await AppScope.of(context).saveEngineSettings(values);
    if (!mounted) return;
    setState(() => saving = false);
    if (ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('设置已保存，将在下一次任务中生效')));
    }
  }
}
