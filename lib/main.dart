import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'engine.dart';
import 'overlays.dart';
import 'painter.dart';

Future<ui.Image?> _loadImg(String path) async {
  try {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  } catch (_) {
    return null;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final imgs = <String, ui.Image>{};
  const keys = ['ground', 'player', 'gun', 'slime', 'zombie', 'goblin', 'boss'];
  for (final k in keys) {
    final img = await _loadImg('assets/$k.png');
    if (img != null) imgs[k] = img;
  }

  runApp(PixelArenaApp(images: imgs));
}

class PixelArenaApp extends StatelessWidget {
  final Map<String, ui.Image> images;

  const PixelArenaApp({super.key, required this.images});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pixel Arena',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFE8A33D),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: GameScreen(images: images),
    );
  }
}

class GameScreen extends StatefulWidget {
  final Map<String, ui.Image> images;

  const GameScreen({super.key, required this.images});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GameEngine g = GameEngine();
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    g.images.addAll(widget.images);
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1000000.0;
    _last = elapsed;
    g.update(dt);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      g.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    g.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14101E),
      body: LayoutBuilder(
        builder: (context, constraints) {
          g.setScreen(Size(constraints.maxWidth, constraints.maxHeight));
          return Stack(
            children: [
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) => g.pointerDown(e.pointer, e.localPosition),
                  onPointerMove: (e) => g.pointerMove(e.pointer, e.localPosition),
                  onPointerUp: (e) => g.pointerUp(e.pointer),
                  onPointerCancel: (e) => g.pointerUp(e.pointer),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: GamePainter(g),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: ListenableBuilder(
                  listenable: g,
                  builder: (context, _) {
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        if (g.state != GameState.menu && g.state != GameState.gameOver)
                          Hud(g: g),
                        if (g.state == GameState.menu) MenuOverlay(g: g),
                        if (g.state == GameState.paused) PauseOverlay(g: g),
                        if (g.state == GameState.levelUp) LevelUpOverlay(g: g),
                        if (g.state == GameState.gameOver) GameOverOverlay(g: g),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
