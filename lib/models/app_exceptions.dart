class LoginRequiredException implements Exception {
  @override
  String toString() => 'LoginRequiredException';
}

class ServerMaintenanceException implements Exception {
  ServerMaintenanceException([this.message = '服务器维护中']);

  final String message;

  @override
  String toString() => message;
}

/// 服务端 5xx（Discuz System Error / 网关错误 / 安全校验拒绝）。
///
/// 与 [ServerMaintenanceException] 区分：后者是服务器主动给出的公告原文，
/// 这里只是把 5xx 的响应体压成一句可展示的原因。原因**不进主文案**，
/// 只作为 [diagnosticDetail] 供错误页的「查看详情」折叠区展示。
class ServerBusyException implements Exception {
  const ServerBusyException({
    required this.statusCode,
    this.detail = '',
    this.securityRejected = false,
  });

  final int statusCode;

  /// 压缩后的响应体摘要（可能为空）。
  final String detail;

  /// 是否被 Discuz 安全校验拦截（非普通网关错误）。
  final bool securityRejected;

  /// 用户可见文案：不暴露服务端实现细节。
  String get message {
    if (securityRejected) return '论坛拒绝了本次请求，请稍后重试';
    return '服务器暂时不可用，请稍后再试';
  }

  /// 折叠区里的技术细节（HTTP 状态 + 服务端原文）。
  String get diagnosticDetail {
    final buffer = StringBuffer('HTTP $statusCode');
    if (securityRejected) {
      buffer.write('\nDiscuz 安全校验拒绝（请求含非法字符）');
    }
    if (detail.isNotEmpty) buffer.write('\n$detail');
    return buffer.toString();
  }

  @override
  String toString() => message;
}

class UpdateCheckException implements Exception {
  const UpdateCheckException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

/// 论坛接入了阿里云 ESA 人机验证：接口返回 HTTP 200 + 滑块验证页 HTML。
///
/// 纯 Dart 跑不了滑块脚本，只能交给内置 WebView 由用户本人完成验证，
/// 再把验证通过后颁发的 HttpOnly Cookie（`acw_sc__v3` / `acw_tc` /
/// `cdn_sec_tc`）同步回 [S1HttpClient] 的 CookieJar。
class HumanVerificationRequiredException implements Exception {
  const HumanVerificationRequiredException({
    this.challengeUrl = '',
    this.userCancelled = false,
  });

  /// 被拦截的原始请求地址，用于验证完成后重试。
  final String challengeUrl;

  /// 用户主动关闭了验证页（区别于「验证没通过」）。
  final bool userCancelled;

  String get message => userCancelled
      ? '论坛要求人机验证，未完成验证无法加载'
      : '论坛要求人机验证，请完成验证后重试';

  @override
  String toString() => message;
}
