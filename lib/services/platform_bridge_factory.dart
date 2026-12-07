import 'package:flutter/foundation.dart';
import 'platform_bridge.dart';
import 'windows_platform_bridge.dart';

PlatformBridge createDefaultPlatformBridge({
  List<String> initialArgs = const [],
}) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    return WindowsPlatformBridge(initialArgs: initialArgs);
  }
  return AndroidPlatformBridge();
}
