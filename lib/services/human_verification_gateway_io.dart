import 'package:flutter_inappwebview/flutter_inappwebview.dart' as iaw;

import '../models/forum_cookie.dart';
import 'esa_challenge.dart';

/// 读取 WebView 里论坛域的 ESA 通行 Cookie。
///
/// `CookieManager.getCookies` 走的是原生 `WKHTTPCookieStore`（iOS）/
/// `android.webkit.CookieManager`（Android），因此 **能读到 HttpOnly**。
/// 这一点是整个验证闭环成立的前提：用 `document.cookie` 是读不到的。
Future<List<ForumCookie>> readForumCookiesFromWebView() async {
  final out = <ForumCookie>[];
  try {
    final manager = iaw.CookieManager.instance();
    final raw = await manager.getCookies(
      url: iaw.WebUri('https://stage1st.com/2b/'),
    );
    for (final cookie in raw) {
      if (!EsaChallenge.passingCookieNames.contains(cookie.name)) continue;
      final path = cookie.path;
      final expires = cookie.expiresDate;
      out.add(
        ForumCookie(
          name: cookie.name,
          value: cookie.value,
          path: (path == null || path.isEmpty) ? '/' : path,
          httpOnly: cookie.isHttpOnly ?? true,
          secure: cookie.isSecure ?? true,
          expires: expires == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(expires),
        ),
      );
    }
  } catch (_) {
    // 平台不支持 / 尚未创建过 WebView：当作没读到，由调用方提示。
    return const <ForumCookie>[];
  }
  return out;
}
