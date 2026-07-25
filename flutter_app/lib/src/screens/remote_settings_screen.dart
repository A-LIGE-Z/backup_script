import 'package:flutter/material.dart';

import '../app.dart';
import 'tasks_screen.dart';

class RemoteSettingsScreen extends StatefulWidget {
  const RemoteSettingsScreen({super.key});

  @override
  State<RemoteSettingsScreen> createState() => _RemoteSettingsScreenState();
}

class _RemoteSettingsScreenState extends State<RemoteSettingsScreen> {
  final formKey = GlobalKey<FormState>();
  final urlController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  String type = '';
  bool stream = true;
  bool keepLocal = false;
  bool passwordVisible = false;
  bool initialized = false;
  bool saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    final config = AppScope.of(context).remoteConfig;
    type = config.type;
    urlController.text = config.url;
    usernameController.text = config.username;
    stream = config.stream;
    keepLocal = config.keepLocal;
    initialized = true;
  }

  @override
  void dispose() {
    urlController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('远程存储')),
    body: SafeArea(
      child: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          children: [
            Text('连接方式', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '', label: Text('关闭')),
                ButtonSegment(value: 'webdav', label: Text('WebDAV')),
                ButtonSegment(value: 'smb', label: Text('SMB')),
              ],
              selected: {type},
              showSelectedIcon: false,
              onSelectionChanged: (value) => setState(() => type = value.first),
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: urlController,
              enabled: type.isNotEmpty,
              keyboardType: TextInputType.url,
              autofillHints: const [AutofillHints.url],
              decoration: InputDecoration(
                labelText: type == 'smb' ? 'SMB 地址' : 'WebDAV 地址',
                hintText: type == 'smb'
                    ? 'smb://server/share'
                    : 'https://server.example/dav',
                prefixIcon: const Icon(Icons.link),
              ),
              validator: (value) {
                if (type.isEmpty) return null;
                final text = value?.trim() ?? '';
                if (type == 'smb' && !text.startsWith('smb://')) {
                  return 'SMB 地址必须以 smb:// 开头';
                }
                if (type == 'webdav' &&
                    !text.startsWith('https://') &&
                    !text.startsWith('http://')) {
                  return 'WebDAV 地址必须以 http:// 或 https:// 开头';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: usernameController,
              enabled: type.isNotEmpty,
              autofillHints: const [AutofillHints.username],
              decoration: const InputDecoration(
                labelText: '用户名',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: passwordController,
              enabled: type.isNotEmpty,
              obscureText: !passwordVisible,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: AppScope.of(context).remoteConfig.hasPassword
                    ? '密码（留空保持不变）'
                    : '密码',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: passwordVisible ? '隐藏密码' : '显示密码',
                  onPressed: type.isEmpty
                      ? null
                      : () =>
                            setState(() => passwordVisible = !passwordVisible),
                  icon: Icon(
                    passwordVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('流式传输'),
              subtitle: const Text('直接写入远程存储，减少本地空间占用'),
              value: stream,
              onChanged: type.isEmpty
                  ? null
                  : (value) => setState(() => stream = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('保留本地副本'),
              subtitle: const Text('远程上传完成后保留设备上的备份'),
              value: keepLocal,
              onChanged: type.isEmpty
                  ? null
                  : (value) => setState(() => keepLocal = value),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: saving ? null : () => save(test: false),
              icon: saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('保存'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: saving || type.isEmpty ? null : () => save(test: true),
              icon: const Icon(Icons.network_check),
              label: const Text('保存并测试连接'),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> save({required bool test}) async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() => saving = true);
    final controller = AppScope.of(context);
    final ok = await controller.saveRemoteConfig(
      type: type,
      url: urlController.text.trim(),
      username: usernameController.text,
      password: passwordController.text.isEmpty
          ? null
          : passwordController.text,
      stream: stream,
      keepLocal: keepLocal,
    );
    if (!mounted) return;
    setState(() => saving = false);
    if (!ok) return;
    passwordController.clear();
    if (!test) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('远程配置已安全保存')));
      return;
    }
    await controller.testRemoteConnection();
    if (!mounted) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TasksScreen()));
  }
}
