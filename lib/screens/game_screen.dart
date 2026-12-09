import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../services/wallet.dart';
import '../services/characters.dart';
import '../services/char_painter.dart';

const double _kCam = 300;

/// type: 0 = small box (jump), 1 = laser bar (slide),
/// 2 = big block (change lane), 3 = diamond.
class _Item {
  final double pos;
  final int lane;
  final int type;
  bool done = false;
  _Item(this.pos, this.lane, this.type);
}

class GameScreen extends StatefulWidget {
  final int level;
  const GameScreen({super.key, required this.level});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rnd = math.Random();
  late final GameChar ch;
  late final int level;
  late final double goal;
  late final double speed;

  final List<_Item> items = [];
  Duration _last = Duration.zero;
  double time = 0;
  double dist = 0;
  int lane = 0;
  double laneX = 0;
  double jumpY = 0;
  double vy = 0;
  double slideT = 0;
  double invuln = 1;
  int lives = 1;
  int hits = 0;
  int gemCount = 0;
  int totalGems = 0;
  int stars = 0;
  bool over = false;
  bool won = false;
  bool paused = false;
  bool _recorded = false;

  Offset _drag = Offset.zero;
  bool _swiped = false;

  @override
  void initState() {
    super.initState();
    level = widget.level.clamp(1, kLevelCount).toInt();
    final id = Wallet.instance.selectedChar;
    ch = kCharacters[(id >= 0 && id < kCharacters.length) ? id : 0];
    lives = 1 + ch.extraLives;
    speed = (520.0 + level * 28) * ch.heliSlow;
    goal = 9000.0 + level * 1500;
    _build();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    // A lost run is saved only when the player leaves, so Replay
    // never adds the same diamonds twice.
    if (hits > 0 && lives <= 0 && !_recorded) {
      Future.microtask(() => _record(false));
    }
    super.dispose();
  }

  void _build() {
    final base = 520.0 + level * 28;
    double pos = 1400;
    while (pos < goal - 700) {
      final gap = base *
          (math.max(0.8, 1.35 - level * 0.035) + _rnd.nextDouble() * 0.3);
      final lanes = [-1, 0, 1]..shuffle(_rnd);
      items.add(_Item(pos, lanes[0], _rnd.nextInt(3)));
      if (_rnd.nextDouble() < 0.1 + level * 0.035) {
        items.add(_Item(pos, lanes[1], _rnd.nextInt(3)));
      }
      final gemLane = _rnd.nextInt(3) - 1;
      for (int i = 0; i < 3; i++) {
        items.add(_Item(pos + gap * 0.35 + i * 90, gemLane, 3));
        totalGems++;
      }
      pos += gap;
    }
  }

  void _tick(Duration elapsed) {
    double dt = (elapsed - _last).inMicroseconds / 1000000.0;
    _last = elapsed;
    if (dt <= 0 || paused || over) return;
    if (dt > 0.04) dt = 0.04;
    _update(dt);
    if (mounted) setState(() {});
  }

  void _update(double dt) {
    time += dt;
    dist += speed * dt;
    if (invuln > 0) invuln -= dt;
    if (slideT > 0) slideT -= dt;
    laneX += (lane - laneX) * math.min(1.0, dt * 14);

    vy -= 9 * dt;
    jumpY += vy * dt;
    if (jumpY <= 0) {
      jumpY = 0;
      vy = 0;
    }

    for (final it in items) {
      if (it.done) continue;
      final z = it.pos - dist;
      if (z > 25 || z < -35) continue;
      if ((laneX - it.lane).abs() > 0.5) continue;
      if (it.type == 3) {
        if (jumpY < 0.6) {
          it.done = true;
          gemCount++;
        }
        continue;
      }
      if (invuln > 0) continue;
      final safe = (it.type == 0 && jumpY > 0.3) ||
          (it.type == 1 && slideT > 0 && jumpY < 0.1);
      if (!safe) {
        it.done = true;
        _hit();
        if (over) return;
      }
    }

    if (dist >= goal) _win();
  }

  void _hit() {
    hits++;
    lives--;
    invuln = 1.5;
    if (lives <= 0) {
      lives = 0;
      over = true;
    }
  }

  void _win() {
    over = true;
    won = true;
    stars = 1;
    if (hits == 0) stars++;
    if (totalGems > 0 && gemCount >= totalGems * 0.6) stars++;
    _record(true);
  }

  void _record(bool win) {
    if (_recorded) return;
    _recorded = true;
    Wallet.instance.finishLevel(
      level: level,
      score: (dist / 10).floor() + gemCount * 10 + (win ? 500 : 0),
      reward: gemCount,
      won: win,
      stars: win ? stars : 0,
    );
  }

  /// Continue from the same place.
  void _replay() {
    setState(() {
      over = false;
      lives = 1 + ch.extraLives;
      invuln = 2;
      jumpY = 0;
      vy = 0;
      slideT = 0;
    });
  }

  void _goNext() {
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => GameScreen(level: level + 1)));
  }

  void _swipe(Offset d) {
    if (over || paused) return;
    if (d.dx.abs() > d.dy.abs()) {
      lane = (lane + (d.dx > 0 ? 1 : -1)).clamp(-1, 1).toInt();
    } else if (d.dy < 0) {
      if (jumpY <= 0) {
        vy = 3.6 * ch.jumpPower;
        slideT = 0;
      }
    } else {
      slideT = 0.7;
      if (jumpY > 0) vy = -5;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) {
                _drag = Offset.zero;
                _swiped = false;
              },
              onPanUpdate: (d) {
                if (_swiped) return;
                _drag += d.delta;
                if (_drag.distance > 18) {
                  _swiped = true;
                  _swipe(_drag);
                }
              },
              child: ClipRect(child: CustomPaint(painter: _RoadPainter(this))),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      _pill(Icons.flag, Colors.white, 'Level $level'),
                      const Spacer(),
                      _pill(Icons.favorite, Colors.redAccent, '$lives'),
                      const SizedBox(width: 6),
                      _pill(Icons.diamond, Colors.lightBlueAccent, '$gemCount'),
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: () {
                          if (!over) setState(() => paused = true);
                        },
                        icon: const Icon(Icons.pause, color: Colors.white),
                        style: IconButton.styleFrom(
                            backgroundColor: Colors.black54),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: (dist / goal).clamp(0.0, 1.0).toDouble(),
                    minHeight: 6,
                    backgroundColor: Colors.black26,
                    color: Colors.amber,
                  ),
                ],
              ),
            ),
          ),
          if (over || paused) _overlay(),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, Color color, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: Colors.black54, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 4),
            Text(text,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      );

  Widget _btn(String label, VoidCallback onTap, {bool main = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: main
            ? FilledButton(onPressed: onTap, child: Text(label))
            : OutlinedButton(
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black),
                onPressed: onTap,
                child: Text(label)),
      ),
    );
  }

  Widget _overlay() {
    final title =
        !over ? 'Paused' : (won ? 'Level Complete' : 'Game Over');
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: Container(
          width: 280,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(28)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.black)),
              if (won)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int s = 1; s <= 3; s++)
                      Icon(s <= stars ? Icons.star : Icons.star_border,
                          size: 36, color: const Color(0xFFFFB300)),
                  ],
                ),
              if (!over)
                _btn('Resume', () => setState(() => paused = false),
                    main: true),
              if (over && !won) _btn('Replay', _replay, main: true),
              if (won && level < kLevelCount)
                _btn('Next level', _goNext, main: true),
              _btn('Back', () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  final _GameScreenState g;
  _RoadPainter(this.g);

  Color _hsv(double hue, double s, double v) =>
      HSVColor.fromAHSV(1, hue % 360, s, v).toColor();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final horizon = h * 0.3;
    final base = h * 0.8;
    final laneW = w * 0.27;
    final charH = laneW * 1.2;
    final hue = (g.level * 47 % 360).toDouble();
    final bend = math.sin(g.dist / 1100) * w * 0.35;
    final p = Paint();

    double sc(double z) => _kCam / (_kCam + z);
    double sy(double s) => horizon + (base - horizon) * s;
    double sx(double lane, double s) {
      final far = math.max(0.0, 1 - s);
      return w / 2 + bend * far * far + lane * laneW * s;
    }

    void quad(double l1, double r1, double s1, double l2, double r2, double s2,
        Color color) {
      final path = Path()
        ..moveTo(sx(l1, s1), sy(s1))
        ..lineTo(sx(r1, s1), sy(s1))
        ..lineTo(sx(r2, s2), sy(s2))
        ..lineTo(sx(l2, s2), sy(s2))
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    // sky
    final sky = Rect.fromLTWH(0, 0, w, horizon + 2);
    canvas.drawRect(
        sky,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_hsv(hue + 200, 0.7, 0.85), _hsv(hue + 180, 0.2, 1)],
          ).createShader(sky));
    p.color = _hsv(hue + 90, 0.55, 0.75);
    canvas.drawRect(Rect.fromLTWH(0, horizon, w, h - horizon), p);

    // road
    const n = 48;
    const far = 0.07;
    const near = 1.6;
    for (int i = 0; i < n; i++) {
      final s1 = far + (near - far) * i / n;
      final s2 = far + (near - far) * (i + 1) / n + 0.003;
      final z = _kCam / s1 - _kCam;
      final odd = ((z + g.dist) / 220).floor().isOdd;
      quad(-1.68, 1.68, s1, -1.68, 1.68, s2,
          odd ? Colors.white : _hsv(hue, 0.7, 0.9));
      quad(-1.52, 1.52, s1, -1.52, 1.52, s2,
          _hsv(hue + 240, 0.25, odd ? 0.52 : 0.47));
      if (!odd) {
        for (final l in const [-0.5, 0.5]) {
          quad(l - 0.02, l + 0.02, s1, l - 0.02, l + 0.02, s2, Colors.white70);
        }
      }
    }

    // chevron arrows
    for (double z = 600 - g.dist % 600; z < 2600; z += 600) {
      final s1 = sc(z);
      final s2 = sc(z + 90);
      final path = Path()
        ..moveTo(sx(-0.3, s1), sy(s1))
        ..lineTo(sx(0, s2), sy(s2))
        ..lineTo(sx(0.3, s1), sy(s1));
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 12 * s1
            ..color = _hsv(hue + 40, 0.8, 1));
    }

    // finish line
    final fz = g.goal - g.dist;
    if (fz < 2800) {
      for (int row = 0; row < 2; row++) {
        final s1 = sc(fz + row * 60);
        final s2 = sc(fz + row * 60 + 60);
        for (int col = 0; col < 12; col++) {
          final l = -1.5 + col * 0.25;
          quad(l, l + 0.25, s1, l, l + 0.25, s2,
              (row + col).isEven ? Colors.black : Colors.white);
        }
      }
    }

    void drawItem(_Item it, double z) {
      final s = sc(z);
      final x = sx(it.lane.toDouble(), s);
      final y = sy(s);
      final u = laneW * s;
      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, 4 * s)
        ..color = const Color(0xFF2B1B17);

      void block(Rect r, Color color) {
        final rr = RRect.fromRectAndRadius(r, Radius.circular(u * 0.08));
        canvas.drawRRect(rr, Paint()..color = color);
        canvas.drawRRect(rr, edge);
      }

      if (it.type == 0) {
        final r = Rect.fromLTRB(x - u * 0.33, y - u * 0.46, x + u * 0.33, y);
        block(r, const Color(0xFFC98B4A));
        canvas.drawLine(r.topLeft, r.bottomRight, edge);
        canvas.drawLine(r.topRight, r.bottomLeft, edge);
      } else if (it.type == 1) {
        for (final side in const [-1.0, 1.0]) {
          block(
              Rect.fromCenter(
                  center: Offset(x + side * u * 0.43, y - u * 0.55),
                  width: u * 0.1,
                  height: u * 1.1),
              const Color(0xFF455A64));
        }
        block(
            Rect.fromLTRB(
                x - u * 0.43, y - u * 1.05, x + u * 0.43, y - u * 0.7),
            const Color(0xFFFF2E63));
        canvas.drawLine(
            Offset(x - u * 0.38, y - u * 0.87),
            Offset(x + u * 0.38, y - u * 0.87),
            Paint()
              ..strokeWidth = math.max(1.0, u * 0.05)
              ..color = Colors.white);
      } else if (it.type == 2) {
        block(Rect.fromLTRB(x - u * 0.43, y - u * 1.45, x + u * 0.43, y),
            _hsv(hue + 160, 0.7, 0.75));
        for (int i = 0; i < 3; i++) {
          final top = y - u * (1.25 - i * 0.4);
          block(Rect.fromLTRB(x - u * 0.33, top, x + u * 0.33, top + u * 0.16),
              const Color(0xFFFFEB3B));
        }
      } else {
        final cy = y - u * 0.35;
        final path = Path()
          ..moveTo(x, cy - u * 0.2)
          ..lineTo(x + u * 0.15, cy)
          ..lineTo(x, cy + u * 0.2)
          ..lineTo(x - u * 0.15, cy)
          ..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFF38E1FF));
        canvas.drawPath(path, edge);
      }
    }

    final visible = g.items.where((it) {
      final z = it.pos - g.dist;
      return z > -90 && z < 2600 && !(it.type == 3 && it.done);
    }).toList()
      ..sort((a, b) => b.pos.compareTo(a.pos));

    for (final it in visible) {
      final z = it.pos - g.dist;
      if (z >= 0) drawItem(it, z);
    }

    // player
    final px = w / 2 + g.laneX * laneW;
    p.color = Colors.black26;
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(px, base), width: charH * 0.55, height: charH * 0.12),
        p);
    if (!(g.invuln > 0 && (g.invuln * 12).floor().isEven)) {
      final sliding = g.slideT > 0 && g.jumpY <= 0;
      drawCharacter(
        canvas,
        g.ch.look,
        feet: Offset(px, base - g.jumpY * charH),
        height: charH,
        time: g.time,
        pose: sliding
            ? CharPose.slide
            : (g.jumpY > 0 ? CharPose.jump : CharPose.run),
        back: true,
      );
    }

    for (final it in visible) {
      final z = it.pos - g.dist;
      if (z < 0) drawItem(it, z);
    }
  }

  @override
  bool shouldRepaint(covariant _RoadPainter old) => true;
}
