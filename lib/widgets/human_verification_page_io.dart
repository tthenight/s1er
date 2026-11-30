import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/constants.dart';
import '../services/esa_challenge.dart';
import '../services/http_client.dart';
import '../services/human_verification_gateway.dart';
import '../services/human_verification_gateway_io.dart'
    show readForumCookiesFromWebView;

/// 内置 WebView 人机验证页。
///
/// 不绕过验证：把论坛页面原样交给用户，由用户本人拖滑块。验证通过后
/// ESA 会下发 HttpOnly Cookie，再由 [syncEsaCookiesToJar] 回填给 dio。
class HumanVerificationPage extends ConsumerStatefulWidget {
  const HumanVerificationPage({super.key, required this.onResolved});

  /// `passed` 为 false 表示用户放弃；`message` 为失败原因。
  final void Function(bool passed, String message) onResolved;

  @override
  ConsumerState<HumanVerificationPage> createState() =>
      _HumanVerificationPageState();
}

class _HumanVerificationPageState extends ConsumerState<HumanVerificationPage> {
  static const String _entryUrl = 'https://stage1st.com/2b/';

  InAppWebViewController? _controller;
  double _progress = 0;
  bool _busy = false;
  String _hint = '';

  Future<void> _tryResolve({bool manual = false}) async {
    if (_busy) return;
    _busy = true;
    try {
      final cookies = await readForumCookiesFromWebView();
      final hasPassing =
          cookies.any((c) => c.name == EsaChallenge.passingCookieNames.first);
      if (!hasPassing) {
        if (manual && mounted) {
          setState(() => _hint = '还没拿到通行凭证，请先把滑块拖到最右边');
        }
        return;
      }
      final jar = ref.read(httpClientProvider).cookieJar;
      final written = await syncEsaCookiesToJar(jar);
      if (!mounted) return;
      if (written > 0) {
        widget.onResolved(true, '');
      } else {
        setState(() => _hint = '读取通行凭证失败，请重试');
      }
    } catch (e) {
      if (mounted) setState(() => _hint = '同步验证状态失败：$e');
    } finally {
      _busy = false;
    }
  }

  Future<void> _openInBrowser() async {
    await launchUrl(Uri.parse(_entryUrl), mode: LaunchMode.externalApplication);
    if (mounted) {
      setState(() => _hint = '浏览器里过完验证后回到这里，点「我已完成验证」');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('完成人机验证'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: '取消',
          onPressed: () => widget.onResolved(false, '已取消验证'),
        ),
      ),
      body: Column(
        children: [
          if (_progress > 0 && _progress < 1)
            LinearProgressIndicator(value: _progress),
          Container(
            width: double.infinity,
            color: scheme.surfaceContainerHighest,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Text(
              _hint.isEmpty
                  ? '论坛启用了阿里云人机验证。在这里把滑块拖到最右边，通过后会自动返回。'
                  : _hint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(_entryUrl)),
              initialSettings: InAppWebViewSettings(
                userAgent: S1Constants.mobileUserAgent,
                javaScriptEnabled: true,
                // iOS：与系统 WKWebView 共享 Cookie Store，
                // 否则 CookieManager 读不到验证后颁发的 HttpOnly Cookie。
                sharedCookiesEnabled: true,
                thirdPartyCookiesEnabled: true,
                transparentBackground: false,
                useHybridComposition: true,
              ),
              onWebViewCreated: (controller) {
                _controller = controller;
              },
              onLoadStop: (controller, url) async {
                // 验证页第一次加载完还不会有通行 Cookie；用户拖完滑块后
                // ESA 会下发 Cookie 并刷新页面，第二次 onLoadStop 才命中。
                await _tryResolve();
              },
              onProgressChanged: (controller, progress) {
                if (!mounted) return;
                setState(() => _progress = progress / 100);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: _openInBrowser,
                    icon: const Icon(Icons.open_in_browser, size: 18),
                    label: const Text('用浏览器打开'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _busy ? null : () => _tryResolve(manual: true),
                    child: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('我已完成验证'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
