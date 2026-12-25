import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'device_adapter.dart';
import 'sound.dart';

/// Things that happen in play. Games send these; each display mode decides
/// what the player hears and feels.
enum JuiceEvent {
  letterPlaced,
  wordFound,
  mistake,
  puzzleSolved,
  screenChanged,
}

abstract interface class JuiceService {
  void send(JuiceEvent event);
}

/// Silent and still. Asks for one full refresh after big changes.
class EinkJuice implements JuiceService {
  EinkJuice(this._device);
  final DeviceAdapter _device;

  @override
  void send(JuiceEvent event) {
    switch (event) {
      case JuiceEvent.puzzleSolved || JuiceEvent.screenChanged:
        // Wait for the new page to be drawn, or the old one gets refreshed.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _device.fullRefresh(),
        );
      case JuiceEvent.letterPlaced ||
          JuiceEvent.wordFound ||
          JuiceEvent.mistake:
        break;
    }
  }
}

class MobileJuice implements JuiceService {
  MobileJuice(this._sound);
  final SoundPlayer _sound;

  @override
  void send(JuiceEvent event) {
    switch (event) {
      case JuiceEvent.letterPlaced:
        HapticFeedback.selectionClick();
        _sound.play(Sound.tap);
      case JuiceEvent.wordFound:
        HapticFeedback.lightImpact();
        _sound.play(Sound.found);
      case JuiceEvent.mistake:
        HapticFeedback.mediumImpact();
        _sound.play(Sound.mistake);
      case JuiceEvent.puzzleSolved:
        HapticFeedback.heavyImpact();
        _sound.play(Sound.solved);
      case JuiceEvent.screenChanged:
        break;
    }
  }
}
