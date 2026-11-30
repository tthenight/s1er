import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart' show rootNavigatorKey;
import '../providers/human_verification_provider.dart';
import 'human_verification_page.dart';

/// 全局人机验证宿主：订阅闸门状态，需要验证时推一个全屏页出来。
///
/// 放在 `MaterialApp.builder` 里，任何页面（含启动首屏）撞到 ESA 滑块页
/// 都能弹出来，不需要每个页面各自处理。
class HumanVerificationHost extends ConsumerStatefulWidget {
  const HumanVerificationHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HumanVerificationHost> createState() =>
      _HumanVerificationHostState();
}

class _HumanVerificationHostState extends ConsumerState<HumanVerificationHost> {
  bool _showing = false;
  int _handledAttempt = 0;

  @override
  void initState() {
    super.initState();
    // 兜底：请求可能早于本 widget 挂载（启动即拉数据），此时 ref.listen
    // 收不到已有状态，帧后补查一次。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = ref.read(humanVerificationProvider);
      if (pending.required && pending.attempt != _handledAttempt) {
        _handledAttempt = pending.attempt;
        _present();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<HumanVerificationState>(humanVerificationProvider, (prev, next) {
      if (!next.required || next.attempt == _handledAttempt) return;
      _handledAttempt = next.attempt;
      _present();
    });

    return widget.child;
  }

  Future<void> _present() async {
    if (_showing || !mounted) return;
    final navigator = rootNavigatorKey.currentState;
    if (navigator == null) {
      // 路由还没准备好：别让请求干等，直接放开闸门。
      ref
          .read(humanVerificationProvider.notifier)
          .completeVerification(passed: false, message: '路由未就绪');
      return;
    }
    _showing = true;
    final notifier = ref.read(humanVerificationProvider.notifier);
    var passed = false;
    var message = '';

    try {
      await navigator.push<void>(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (routeContext) => HumanVerificationPage(
            onResolved: (ok, msg) {
              passed = ok;
              message = msg;
              if (Navigator.of(routeContext).canPop()) {
                Navigator.of(routeContext).pop();
              }
            },
          ),
        ),
      );
    } finally {
      _showing = false;
      // 无论用户通过还是关掉，都必须解开闸门，否则挂在里面的请求永不返回。
      notifier.completeVerification(passed: passed, message: message);
    }
  }
}
