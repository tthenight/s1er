import '../models/forum_cookie.dart';

/// Web 端没有原生 Cookie Store：ESA 的通行 Cookie 是 HttpOnly，
/// 浏览器 JS 读不到，代理服务也无法代为完成滑块。
///
/// 返回空列表，由界面提示「请在手机 App 内完成验证」。
Future<List<ForumCookie>> readForumCookiesFromWebView() async =>
    const <ForumCookie>[];
