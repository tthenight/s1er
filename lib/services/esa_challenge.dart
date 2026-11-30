import 'dart:convert';

import 'package:dio/dio.dart';

/// 阿里云 ESA / WAF 人机验证拦截的识别。
///
/// 论坛开启人机验证后，所有接口（含 Mobile API）会返回 **HTTP 200** +
/// `text/html` 的滑块验证页，而不是 JSON。Dio 不会把它算成错误，业务层
/// 拿到 HTML 去 `jsonDecode` 只会得到 `FormatException`，用户看到的是
/// 误导性的「数据解析失败」。
///
/// 判据来自实测响应（2026-11-30）：
/// - `Server: ESA`，或 `X-Tengine-Error: denied by http_security_level`
/// - 响应体含 `_waf_is_mobile` / `aliyunCaptcha` / `CF_APP_WAF` 之一
/// - `Content-Type` 为 HTML
///
/// 只做特征匹配，不尝试绕过验证。
class EsaChallenge {
  const EsaChallenge._();

  /// 通行 Cookie（HttpOnly）。验证通过后由 ESA 颁发，缺一个都仍会被拦。
  static const List<String> passingCookieNames = [
    'acw_sc__v3',
    'acw_tc',
    'cdn_sec_tc',
  ];

  /// 判断一个响应是否为 ESA 验证页。
  static bool matchesResponse(Response<dynamic> response) {
    if (response.statusCode != 200) return false;

    final headers = response.headers;
    final server = (headers.value('server') ?? '').toLowerCase();
    final tengine = (headers.value('x-tengine-error') ?? '').toLowerCase();
    final serverLooksEsa = server.contains('esa');
    final deniedByWaf = tengine.contains('http_security_level');

    final body = bodyText(response.data);
    if (body.isEmpty) return false;
    // 真业务响应不会这么小；验证页实测 12KB 左右。
    if (body.length > 262144) return false;

    final hasWafMarker = body.contains('_waf_is_mobile') ||
        body.contains('aliyunCaptcha') ||
        body.contains('CF_APP_WAF') ||
        body.contains('acw_sc__v3');
    if (!hasWafMarker) return false;

    // 有 WAF 特征就够了：部分节点不回 Server: ESA（CDN 直连）。
    return serverLooksEsa || deniedByWaf || body.contains('_waf_is_mobile');
  }

  /// 把任意响应体转成文本（HTML 页面在 Dio 里是 String）。
  static String bodyText(dynamic data) {
    if (data is String) return data;
    if (data is List<int>) return utf8.decode(data, allowMalformed: true);
    return '';
  }

  /// 该响应是否属于「人机验证」而非其它业务错误。
  static bool isChallengeData(dynamic data) {
    final body = bodyText(data);
    if (body.isEmpty || body.length > 262144) return false;
    return body.contains('_waf_is_mobile') ||
        body.contains('CF_APP_WAF') ||
        body.contains('aliyunCaptcha');
  }

  /// 响应头里是否已带通行 Cookie（用于验证完成后的自检）。
  static bool hasPassingCookie(Iterable<String> cookieHeaders) {
    for (final raw in cookieHeaders) {
      for (final name in passingCookieNames) {
        if (raw.contains('$name=')) return true;
      }
    }
    return false;
  }
}
