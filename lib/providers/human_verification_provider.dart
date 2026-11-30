import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 人机验证等待态。
class HumanVerificationState {
  const HumanVerificationState({
    this.required = false,
    this.challengeUrl = '',
    this.attempt = 0,
    this.message = '',
  });

  /// 是否有请求正卡在验证页等你拖滑块。
  final bool required;

  /// 被拦截的请求地址（仅用于展示/诊断）。
  final String challengeUrl;

  /// 递增计数：每次新发起验证都 +1，界面据此判断「是新的一轮」而不是
  /// 上一次弹窗关闭后的残留状态。
  final int attempt;

  /// 上一次失败原因（例如「没读到通行 Cookie」）。
  final String message;

  @override
  String toString() => 'HumanVerificationState(required: $required, '
      'attempt: $attempt, message: $message)';
}

/// 人机验证闸门。
///
/// HTTP 层撞到 ESA 滑块页时调用 [requireVerification]，拿到的 future 会在
/// 用户完成（或放弃）验证后complete；HTTP 层据此决定是否重试原请求。
class HumanVerificationNotifier extends Notifier<HumanVerificationState> {
  Completer<bool>? _gate;

  @override
  HumanVerificationState build() => const HumanVerificationState();

  /// 由 [S1HttpClient] 调用。
  ///
  /// 并发请求共用同一个闸门：第一个请求把状态置为 required 触发弹窗，
  /// 其余请求直接 await 同一个 future，不会弹第二遍。
  Future<bool> requireVerification(String url) {
    final pending = _gate;
    if (pending != null) return pending.future;

    final gate = Completer<bool>();
    _gate = gate;
    state = HumanVerificationState(
      required: true,
      challengeUrl: url,
      attempt: state.attempt + 1,
    );
    return gate.future;
  }

  /// 用户完成验证（[passed] 为 true）或主动放弃。
  ///
  /// 必须调用：不调用的话所有等待中的请求会一直挂着。
  void completeVerification({required bool passed, String message = ''}) {
    final gate = _gate;
    _gate = null;
    state = HumanVerificationState(
      required: false,
      attempt: state.attempt,
      message: message,
    );
    if (gate != null && !gate.isCompleted) gate.complete(passed);
  }

  /// 是否有等待中的验证（供界面判断要不要弹）。
  bool get isPending => _gate != null;
}

final humanVerificationProvider =
    NotifierProvider<HumanVerificationNotifier, HumanVerificationState>(
  HumanVerificationNotifier.new,
);
