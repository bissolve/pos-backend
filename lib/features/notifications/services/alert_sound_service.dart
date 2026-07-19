import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

class _Tone {
  final double freq;
  final double durationSec;
  const _Tone(this.freq, this.durationSec);
}

/// Plays a short "new order" chime, synthesized as raw PCM/WAV bytes at
/// runtime rather than bundled as an asset file — avoids needing to source
/// and license a sound file just for a two-tone alert.
class AlertSoundService {
  final AudioPlayer _player = AudioPlayer();
  Uint8List? _cachedChime;

  Future<void> playNewOrderChime() async {
    _cachedChime ??= _buildChimeWav();
    try {
      await _player.stop();
      await _player.play(BytesSource(_cachedChime!, mimeType: 'audio/wav'));
    } catch (_) {
      // Best-effort — a missing audio output device shouldn't break the app.
    }
  }

  void dispose() => _player.dispose();

  Uint8List _buildChimeWav() {
    const sampleRate = 44100;
    const notes = [
      _Tone(880, 0.15), // A5
      _Tone(0, 0.03), // brief silence between notes
      _Tone(1318, 0.28), // E6
    ];

    final samples = <double>[];
    for (final note in notes) {
      final count = (sampleRate * note.durationSec).round();
      for (var i = 0; i < count; i++) {
        if (note.freq == 0) {
          samples.add(0);
          continue;
        }
        final t = i / sampleRate;
        final fade = (1 - (i / count)).clamp(0.0, 1.0); // avoid clicks
        samples.add(sin(2 * pi * note.freq * t) * 0.5 * fade);
      }
    }
    return _pcm16Wav(samples, sampleRate);
  }

  Uint8List _pcm16Wav(List<double> samples, int sampleRate) {
    final dataLength = samples.length * 2;
    final buffer = BytesBuilder();

    void writeString(String s) => buffer.add(s.codeUnits);
    void writeUint32(int v) => buffer.add([
          v & 0xff,
          (v >> 8) & 0xff,
          (v >> 16) & 0xff,
          (v >> 24) & 0xff,
        ]);
    void writeUint16(int v) => buffer.add([v & 0xff, (v >> 8) & 0xff]);

    writeString('RIFF');
    writeUint32(36 + dataLength);
    writeString('WAVE');
    writeString('fmt ');
    writeUint32(16);
    writeUint16(1); // PCM
    writeUint16(1); // mono
    writeUint32(sampleRate);
    writeUint32(sampleRate * 2); // byte rate
    writeUint16(2); // block align
    writeUint16(16); // bits per sample
    writeString('data');
    writeUint32(dataLength);

    for (final s in samples) {
      final intSample = (s.clamp(-1.0, 1.0) * 32767).round();
      buffer.add([intSample & 0xff, (intSample >> 8) & 0xff]);
    }

    return buffer.toBytes();
  }
}
