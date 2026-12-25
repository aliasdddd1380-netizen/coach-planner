import 'package:flutter/services.dart';

/// نگه‌دارنده ایمن روشن‌ماندن صفحه (Wake Lock) بدون وابستگی به پلاگین‌های بومی شکننده
/// در صورت عدم ثبت کانال بومی، بدون خطا و به‌صورت آرام به حالت نمایش بصری داخل اپ برمی‌گردد.
class WakeLockHelper {
  WakeLockHelper._();

  static const MethodChannel _channel = MethodChannel('coach_ali_asadi/wakelock');

  static Future<bool> setEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod<void>(enabled ? 'enable' : 'disable');
      return true;
    } catch (_) {
      // Safe fallback when native handler isn't registered
      return false;
    }
  }
}
