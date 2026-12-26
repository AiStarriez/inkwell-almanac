import 'package:flutter/foundation.dart';

import '../model/look.dart';

/// The only place that may know about a specific e-reader.
abstract interface class DeviceAdapter {
  /// Redraws the whole panel once to clear ghosting.
  Future<void> fullRefresh();

  static DeviceAdapter forMaker(String maker) =>
      _isOnyx(maker) ? const OnyxDeviceAdapter() : const PlainDeviceAdapter();

  /// The mode to start in, before the player has chosen one.
  static DisplayMode defaultMode(String maker) {
    const others = ['bigme', 'meebook', 'dasung'];
    final name = maker.toLowerCase();
    return _isOnyx(maker) || others.any(name.contains)
        ? DisplayMode.eink
        : DisplayMode.mobile;
  }

  static bool _isOnyx(String maker) {
    final name = maker.toLowerCase();
    return name.contains('onyx') || name.contains('boox');
  }
}

/// Phones, tablets and e-readers we have no special support for.
class PlainDeviceAdapter implements DeviceAdapter {
  const PlainDeviceAdapter();

  @override
  Future<void> fullRefresh() async {}
}

/// Boox devices. STUB: the Onyx SDK is not wired in yet, so this only logs in
/// debug builds. Replace the body with a Kotlin platform-channel call.
class OnyxDeviceAdapter implements DeviceAdapter {
  const OnyxDeviceAdapter();

  @override
  Future<void> fullRefresh() async {
    if (kDebugMode) debugPrint('Onyx full refresh requested (stub)');
  }
}
