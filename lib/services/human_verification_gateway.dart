import 'package:cookie_jar/cookie_jar.dart';

import '../models/forum_cookie.dart';
import 'human_verification_gateway_io.dart'
    if (dart.library.js_interop) 'human_verification_gateway_web.dart';

/// 论坛站点域。ESA 的通行 Cookie 是 host-only，必须同时覆盖裸域与子域，
/// 否则 `img.stage1st.com` 之类的请求仍会被拦。
const String forumCookieDomain = 'stage1st.com';

/// 从系统 WebView 的 Cookie Store 读取 ESA 通行 Cookie，并写入 [jar]。
///
/// 为什么要绕这一圈：ESA 颁发的是 **HttpOnly** Cookie，Dart 侧的网络栈
/// 看不到它，只能由原生 `WKHTTPCookieStore`（iOS）/ `CookieManager`
/// （Android）读出，再以普通 Cookie 的形式回填给 dio 的 CookieJar。
///
/// 返回写入的条数；0 表示没读到（用户还没验证通过）。
Future<int> syncEsaCookiesToJar(PersistCookieJar jar) async {
  final cookies = await readForumCookiesFromWebView();
  if (cookies.isEmpty) return 0;

  final uri = Uri.parse('https://$forumCookieDomain/2b/');
  final payload = <Cookie>[];
  for (final c in cookies) {
    // 裸域与 `.stage1st.com` 各存一份：dio 按请求 host 精确匹配，
    // host-only 的 Cookie 不会自动带给子域。
    payload.add(_clone(c, forumCookieDomain));
    payload.add(_clone(c, '.$forumCookieDomain'));
  }
  await jar.saveFromResponse(uri, payload);
  return cookies.length;
}

Cookie _clone(ForumCookie c, String domain) {
  final copy = Cookie(c.name, c.value)
    ..domain = domain
    ..path = c.path.isEmpty ? '/' : c.path
    ..httpOnly = c.httpOnly
    ..secure = c.secure;
  final expires = c.expires;
  if (expires != null) copy.expires = expires;
  return copy;
}
