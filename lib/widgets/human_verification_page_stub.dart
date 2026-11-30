import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// 当前平台没有可用的内置 WebView（Web 端）。
///
/// ESA 的通行 Cookie 是 HttpOnly，浏览器脚本读不到，也没法跨设备搬运，
/// 因此这里只给出提示并提供「在浏览器打开」入口。
class HumanVerificationPage extends StatelessWidget {
  const HumanVerificationPage({super.key, required this.onResolved});

  final void Function(bool passed, String message) onResolved;

  static const String _entryUrl = 'https://stage1st.com/2b/';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('完成人机验证'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: '取消',
          onPressed: () => onResolved(false, '已取消验证'),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.smartphone, size: 48),
              const SizedBox(height: 16),
              Text(
                '论坛开启了人机验证',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                '当前平台无法内置验证页。请在手机 App 里完成一次验证，'
                '验证状态会保存在本机。',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () async {
                  await launchUrl(
                    Uri.parse(_entryUrl),
                    mode: LaunchMode.externalApplication,
                  );
                },
                icon: const Icon(Icons.open_in_browser, size: 18),
                label: const Text('用浏览器打开'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
