import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'engine.dart';
import 'overlays.dart';
import 'painter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const PixelArenaApp());
}

class PixelArenaApp extends StatelessWidget {
  const PixelArenaApp({super.key});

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
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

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
