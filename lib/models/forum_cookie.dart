/// 从原生 WebView Cookie Store 读出来的 Cookie 快照。
///
/// 不用 `cookie_jar` 的 `Cookie` 直接跨层传递：iOS 原生返回的是
/// `WKHTTPCookieStore` 的条目，字段语义与 Dart 侧不完全一致（`expiresDate`
/// 可能是毫秒时间戳，`domain` 可能为空表示 host-only），先归一化再回填。
class ForumCookie {
  const ForumCookie({
    required this.name,
    required this.value,
    this.path = '/',
    this.httpOnly = true,
    this.secure = true,
    this.expires,
  });

  final String name;
  final String value;
  final String path;
  final bool httpOnly;
  final bool secure;
  final DateTime? expires;

  @override
  String toString() => '$name=${value.length > 8 ? '…' : value}';
}
