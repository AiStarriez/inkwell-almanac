import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Sound {
  tap([880], 0.06),
  found([660, 880], 0.12),
  mistake([220], 0.15),
  solved([523, 659, 784, 1047], 0.4);

  const Sound(this.notes, this.noteSeconds);

  /// Frequencies in hertz, started 90 ms apart.
  final List<double> notes;
  final double noteSeconds;
}

abstract interface class SoundPlayer {
  void play(Sound sound);
}

/// Plays short chimes made in code, so there are no audio files to license.
class ChimePlayer implements SoundPlayer {
  final Map<Sound, Future<AudioPlayer>> _players = {};

  Future<AudioPlayer> _open(Sound sound) async {
    final player = AudioPlayer();
    await player.setAudioContext(
      AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
        respectSilence: true,
      ).build(),
    );
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(BytesSource(chimeWav(sound), mimeType: 'audio/wav'));
    return player;
  }

  @override
  Future<void> play(Sound sound) async {
    try {
      final player = await (_players[sound] ??= _open(sound));
      await player.seek(Duration.zero);
      await player.resume();
    } catch (e) {
      // A missing chime must never interrupt play.
      debugPrint('Could not play $sound: $e');
    }
  }
}

/// A 16-bit mono WAV of [sound]'s notes, each fading out.
@visibleForTesting
Uint8List chimeWav(Sound sound) {
  const rate = 22050;
  final seconds = 0.09 * (sound.notes.length - 1) + sound.noteSeconds + 0.02;
  final samples = Float64List((seconds * rate).ceil());
  for (final (i, hertz) in sound.notes.indexed) {
    final start = (0.09 * i * rate).round();
    final length = (sound.noteSeconds * rate).round();
    for (var n = 0; n < length; n++) {
      final t = n / rate;
      final attack = min(1.0, t / 0.01);
      final fade = pow(1 - n / length, 2);
      samples[start + n] += 0.14 * attack * fade * sin(2 * pi * hertz * t);
    }
  }
  final bytes = ByteData(44 + samples.length * 2);
  void tag(int at, String s) {
    for (var i = 0; i < 4; i++) {
      bytes.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  bytes.setUint32(4, 36 + samples.length * 2, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, rate, Endian.little);
  bytes.setUint32(28, rate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  bytes.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final s = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    bytes.setInt16(44 + i * 2, s, Endian.little);
  }
  return bytes.buffer.asUint8List();
}
