import 'package:flutter/material.dart';

import 'engine.dart';
import 'upgrades.dart';

const Color kInk = Color(0xFF1A1020);
const Color kGold = Color(0xFFFFC857);

const TextStyle kHudStyle = TextStyle(
  color: Colors.white,
  fontSize: 13,
  fontWeight: FontWeight.w800,
  shadows: [Shadow(color: Color(0xFF000000), offset: Offset(1, 1))],
);

TextStyle _style(double size, {Color color = Colors.white, FontWeight weight = FontWeight.w800}) {
  return TextStyle(
    color: color,
    fontSize: size,
    fontWeight: weight,
    shadows: const [Shadow(color: Color(0xFF000000), offset: Offset(1.5, 1.5))],
  );
}

class PixelButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color color;

  const PixelButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = const Color(0xFFE8A33D),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: kInk, width: 3),
          boxShadow: const [BoxShadow(color: kInk, offset: Offset(0, 4))],
        ),
        child: Text(label, style: _style(18, color: kInk).copyWith(shadows: const [])),
      ),
    );
  }
}

class PixelBar extends StatelessWidget {
  final double ratio;
  final Color color;
  final double height;

  const PixelBar({
    super.key,
    required this.ratio,
    required this.color,
    this.height = 12,
  });

  @override
  Widget build(BuildContext context) {
    final r = ratio.isNaN ? 0.0 : ratio.clamp(0.0, 1.0).toDouble();
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF3A3050),
        border: Border.all(color: kInk, width: 2),
      ),
      child: FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: r,
        heightFactor: 1.0,
        child: Container(color: color),
      ),
    );
  }
}

// ------------------------------------------------------------------ HUD

class Hud extends StatelessWidget {
  final GameEngine g;

  const Hud({super.key, required this.g});

  @override
  Widget build(BuildContext context) {
    final hpRatio = g.stats.maxHp <= 0 ? 0.0 : g.stats.hp / g.stats.maxHp;
    final xpRatio = g.xpNeed <= 0 ? 0.0 : g.xp / g.xpNeed;
    final hpColor = hpRatio > 0.3 ? const Color(0xFF59C94B) : const Color(0xFFFF5C5C);

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(60, 8, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        color: kGold,
                        child: Text(
                          'المستوى ${g.level}',
                          style: _style(13, color: kInk).copyWith(shadows: const []),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: PixelBar(
                          ratio: xpRatio,
                          color: const Color(0xFF5CE1E6),
                          height: 14,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('🕒 ${g.timeText}', style: kHudStyle),
                      const SizedBox(width: 10),
                      Text('💀 ${g.kills}', style: kHudStyle),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 200,
                    child: Row(
                      children: [
                        const Text('❤️', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: PixelBar(ratio: hpRatio, color: hpColor, height: 12),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${g.stats.hp.ceil()}/${g.stats.maxHp.round()}',
                          style: kHudStyle,
                        ),
                      ],
                    ),
                  ),
                  if (g.bossAlert > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          '⚠️ زعيم قادم!',
                          style: _style(26, color: const Color(0xFFFF5C5C)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 8,
          left: 12,
          child: GestureDetector(
            onTap: g.pause,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 40,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF2A2140),
                border: Border.all(color: kInk, width: 3),
                boxShadow: const [BoxShadow(color: kInk, offset: Offset(0, 3))],
              ),
              child: const Icon(Icons.pause, color: Colors.white, size: 20),
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ الشاشات

class _Dim extends StatelessWidget {
  final Widget child;

  const _Dim({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xD014101E),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }
}

class MenuOverlay extends StatelessWidget {
  final GameEngine g;

  const MenuOverlay({super.key, required this.g});

  @override
  Widget build(BuildContext context) {
    return _Dim(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('ساحة البكسل', style: _style(42, color: kGold, weight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text('اهزم الأعداء، ارتقِ بالمستوى، واختر تعزيزك', style: _style(15)),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2140),
                border: Border.all(color: kInk, width: 3),
              ),
              child: Text(
                '🕹️ الإصبع الأيسر: تحرّك\n'
                '🎯 الإصبع الأيمن: صوّب وأطلق يدويًا\n'
                'وبدون لمس الأيمن يُطلق البطل تلقائيًا على أقرب عدو',
                textAlign: TextAlign.center,
                style: _style(13, weight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 16),
          PixelButton(label: 'ابدأ اللعب', onTap: g.start),
        ],
      ),
    );
  }
}

class PauseOverlay extends StatelessWidget {
  final GameEngine g;

  const PauseOverlay({super.key, required this.g});

  @override
  Widget build(BuildContext context) {
    return _Dim(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('إيقاف مؤقت', style: _style(34, color: kGold, weight: FontWeight.w900)),
          const SizedBox(height: 16),
          PixelButton(label: 'متابعة', onTap: g.resume),
          const SizedBox(height: 12),
          PixelButton(
            label: 'لعبة جديدة',
            onTap: g.start,
            color: const Color(0xFF9AA0B5),
          ),
        ],
      ),
    );
  }
}

class GameOverOverlay extends StatelessWidget {
  final GameEngine g;

  const GameOverOverlay({super.key, required this.g});

  @override
  Widget build(BuildContext context) {
    return _Dim(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('انتهت اللعبة', style: _style(36, color: const Color(0xFFFF5C5C), weight: FontWeight.w900)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2140),
              border: Border.all(color: kInk, width: 3),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('⭐ وصلت للمستوى ${g.level}', style: _style(16)),
                const SizedBox(height: 4),
                Text('💀 أعداء مهزومون: ${g.kills}', style: _style(16)),
                const SizedBox(height: 4),
                Text('🕒 مدة النجاة: ${g.timeText}', style: _style(16)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PixelButton(label: 'العب مرة أخرى', onTap: g.start),
        ],
      ),
    );
  }
}

class LevelUpOverlay extends StatelessWidget {
  final GameEngine g;

  const LevelUpOverlay({super.key, required this.g});

  static const List<Color> _accents = [
    Color(0xFFE8A33D),
    Color(0xFF5CA8FF),
    Color(0xFFE56BA6),
  ];

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[];
    for (int i = 0; i < g.choices.length; i++) {
      if (i > 0) cards.add(const SizedBox(width: 12));
      cards.add(_card(i, g.choices[i]));
    }
    return _Dim(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('⬆️ ارتقيت إلى المستوى ${g.level}!',
              style: _style(26, color: kGold, weight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('اختر تعزيزًا واحدًا فقط', style: _style(15)),
          const SizedBox(height: 14),
          Row(mainAxisSize: MainAxisSize.min, children: cards),
        ],
      ),
    );
  }

  Widget _card(int index, UpgradeDef def) {
    final accent = _accents[index % _accents.length];
    final cur = g.upgradeLevel(def.id);
    return GestureDetector(
      onTap: () => g.choose(index),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 190,
        height: 168,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2140),
          border: Border.all(color: accent, width: 3),
          boxShadow: const [BoxShadow(color: kInk, offset: Offset(0, 5))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(def.emoji, style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 4),
            Text(def.name, textAlign: TextAlign.center, style: _style(17, color: accent)),
            const SizedBox(height: 4),
            Text(def.desc,
                textAlign: TextAlign.center,
                style: _style(12, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            if (def.maxLevel > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                color: kInk,
                child: Text(
                  'المستوى ${cur + 1}/${def.maxLevel}',
                  style: _style(11, color: Colors.white70),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
