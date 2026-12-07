import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DesktopWindowService {
  DesktopWindowService._();

  static const MethodChannel _channel =
      MethodChannel('com.txteditor.txt_editor/platform');

  static final ValueNotifier<bool> isMaximizedNotifier =
      ValueNotifier<bool>(false);
  static Future<void> Function()? _closeHandler;
  static bool _handlerRegistered = false;

  static bool get isWindowsDesktop =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static void _ensureCallbackHandler() {
    if (_handlerRegistered || !isWindowsDesktop) return;
    _handlerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onWindowCloseRequested':
          final handler = _closeHandler;
          if (handler != null) {
            await handler();
          } else {
            await close();
          }
          return true;
        case 'onWindowMaximizedChanged':
          final maximized = call.arguments as bool? ?? false;
          if (isMaximizedNotifier.value != maximized) {
            isMaximizedNotifier.value = maximized;
          }
          return true;
      }
      return null;
    });
  }

  static Future<void> setCloseHandler(Future<void> Function()? handler) async {
    _closeHandler = handler;
    if (!isWindowsDesktop) return;
    _ensureCallbackHandler();
    try {
      await _channel.invokeMethod<bool>(
        'setWindowCloseIntercept',
        <String, Object?>{'enabled': handler != null},
      );
    } on MissingPluginException {
      // Ignore in widget tests or unsupported hosts.
    } on PlatformException {
      // Ignore platform errors.
    }
  }

  static Future<void> startDrag() async {
    if (!isWindowsDesktop) return;
    try {
      await _channel.invokeMethod<bool>('windowStartDrag');
    } on MissingPluginException {
      // Ignore in widget tests or unsupported hosts.
    } on PlatformException {
      // Ignore platform errors.
    }
  }

  static Future<void> startResizeTop() async {
    if (!isWindowsDesktop) return;
    try {
      await _channel.invokeMethod<bool>('windowStartResizeTop');
    } on MissingPluginException {
      // Ignore in widget tests.
    } on PlatformException {
      // Ignore platform errors.
    }
  }

  static Future<void> startResizeTopLeft() async {
    if (!isWindowsDesktop) return;
    try {
      await _channel.invokeMethod<bool>('windowStartResizeTopLeft');
    } on MissingPluginException {
      // Ignore in widget tests.
    } on PlatformException {
      // Ignore platform errors.
    }
  }

  static Future<void> startResizeTopRight() async {
    if (!isWindowsDesktop) return;
    try {
      await _channel.invokeMethod<bool>('windowStartResizeTopRight');
    } on MissingPluginException {
      // Ignore in widget tests.
    } on PlatformException {
      // Ignore platform errors.
    }
  }

  static Future<void> minimize() async {
    if (!isWindowsDesktop) return;
    try {
      await _channel.invokeMethod<bool>('windowMinimize');
    } on MissingPluginException {
      // Ignore in widget tests.
    } on PlatformException {
      // Ignore platform errors.
    }
  }

  static Future<bool> toggleMaximize() async {
    if (!isWindowsDesktop) return false;
    _ensureCallbackHandler();
    try {
      final result =
          await _channel.invokeMethod<bool>('windowToggleMaximize') ?? false;
      isMaximizedNotifier.value = result;
      return result;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> isMaximized() async {
    if (!isWindowsDesktop) return false;
    _ensureCallbackHandler();
    try {
      final result =
          await _channel.invokeMethod<bool>('windowIsMaximized') ?? false;
      if (isMaximizedNotifier.value != result) {
        isMaximizedNotifier.value = result;
      }
      return result;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> close() async {
    if (!isWindowsDesktop) return;
    try {
      await _channel.invokeMethod<bool>('windowClose');
    } on MissingPluginException {
      // Ignore in widget tests.
    } on PlatformException {
      // Ignore platform errors.
    }
  }
}
