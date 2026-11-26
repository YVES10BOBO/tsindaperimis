import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// Amajwi magufi yo mu Myitozo: rimwe iyo igisubizo ari cyo, irindi iyo atari cyo.
/// Ari muri app, bityo ntakenera internet.
class AnswerSounds {
  static const String _correct = 'assets/sounds/correct.wav';
  static const String _wrong = 'assets/sounds/wrong.wav';

  /// Created on the first sound only, so a muted session opens no player.
  final Map<String, AudioPlayer> _players = <String, AudioPlayer>{};

  Future<void> play({required bool correct}) async {
    final String asset = correct ? _correct : _wrong;
    try {
      AudioPlayer? player = _players[asset];
      if (player == null) {
        // No audio focus: a short effect must not stop the learner's music.
        player = AudioPlayer(handleAudioSessionActivation: false);
        _players[asset] = player;
        await player.setAsset(asset);
      }
      await player.pause();
      await player.seek(Duration.zero);
      unawaited(player.play());
    } catch (_) {
      // A sound that cannot play must never interrupt the practice.
    }
  }

  void stop() {
    for (final AudioPlayer player in _players.values) {
      unawaited(player.pause().catchError((Object _) {}));
    }
  }

  void dispose() {
    for (final AudioPlayer player in _players.values) {
      unawaited(player.dispose().catchError((Object _) {}));
    }
    _players.clear();
  }
}
