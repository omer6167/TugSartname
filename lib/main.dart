import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/data.dart';
import 'game/tug_game.dart';
import 'ui/hud.dart';
import 'ui/panels.dart';
import 'ui/tower_panel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  runApp(const TugApp());
}

class TugApp extends StatefulWidget {
  const TugApp({super.key});

  @override
  State<TugApp> createState() => _TugAppState();
}

class _TugAppState extends State<TugApp> {
  // Reklam servisi platforma göre buradan değiştirilecek
  // (Poki, CrazyGames, AdMob). Şimdilik sahte servis kullanılıyor.
  late final TugGame _game = TugGame();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kGameTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      home: Scaffold(
        backgroundColor: const Color(0xFF1E1A16),
        body: GameWidget<TugGame>(
          game: _game,
          overlayBuilderMap: {
            'hud': (context, game) => Hud(game: game),
            'gameOver': (context, game) => GameOverPanel(game: game),
            'pause': (context, game) => PausePanel(game: game),
            'tower': (context, game) => TowerPanel(game: game),
          },
          initialActiveOverlays: const ['hud'],
        ),
      ),
    );
  }
}
