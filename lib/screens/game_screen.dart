import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../services/wallet.dart';
import '../services/characters.dart';

const double _kGround = 520;
const double _kPlayerX = 90;
const double _kViewH = 640;

const List<Color> _skyTop = [
  Color(0xFF4FC3F7),
  Color(0xFFFF8A65),
  Color(0xFF1A237E),
];
const List<Color> _skyBottom = [
  Color(0xFFE1F5FE),
  Color(0xFFFFE0B2),
  Color(0xFF5C6BC0),
];
const List<Color> _hillColor = [
  Color(0xFF81C784),
  Color(0xFF8D6E63),
  Color(0xFF283593),
];
const List<Color> _groundColor = [
  Color(0xFF6D4C41),
  Color(0xFF5D4037),
  Color(0xFF1B1B3A),
];
const List<Color> _grassColor = [
  Color(0xFF43A047),
  Color(0xFF8D6E63),
  Color(0xFF3949AB),
];

/// Obstacle: 0 = box (jump), 1 = spikes (jump), 2 = laser bar (slide under).
class _Obs {
  final double x;
  final int type;
  _Obs(this.x, this.type);

  double get w => type == 0 ? 40.0 : (type == 1 ? 46.0 : 70.0);

  Rect rect(double dist) {
    final sx = x - dist;
    if (type == 0) return Rect.fromLTWH(sx, _kGround - 46, 40, 46);
    if (type == 1) return Rect.fromLTWH(sx, _kGround - 28, 46, 28);
    return Rect.fromLTWH(sx, _kGround - 86, 70, 52);
  }
}

class _Gem {
  final double x;
  final double y;
  bool taken = false;
  _Gem(this.x, this.y);
}

class _Shot {
  double x;
  double y;
  double vx;
  double vy;
  final bool missile;
  double age = 0;
  bool dead = false;
  _Shot(this.x, this.y, this.vx, this.vy, this.missile);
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
  final Random _rnd = Random();
  late final GameChar ch;
  late final int level;
  late final double goal;

  Duration _last = Duration.zero;
  double vw = 300;

  double time = 0;
  double dist = 0;
  double speed = 220;
  double py = _kGround;
  double vy = 0;
  double slideT = 0;
  double invuln = 0;
  int lives = 1;
  int hits = 0;
  int gemCount = 0;
  int totalGems = 0;
  int reward = 0;
  int stars = 0;
  bool over = false;
  bool won = false;
  bool paused = false;

  final List<_Obs> obs = [];
  final List<_Gem> gemList = [];
  final List<_Shot> shots = [];
  double _nextObs = 650;
  double _fireT = 2.0;
  double _missileT = 6.0;

  double _acc = 0;
  bool _swiped = false;

  @override
  void initState() {
    super.initState();
    level = widget.level.clamp(1, kLevelCount).toInt();
    final idx = Wallet.instance.selectedChar;
    ch = kCharacters[(idx >= 0 && idx < kCharacters.length) ? idx : 0];
    goal = 4000.0 + level * 800.0;
    lives = 1 + ch.extraLives;
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  double get hx => 70 + 8 * sin(time * 1.4);
  double get hy => 110 + 14 * sin(time * 2.1);
  bool get sliding => slideT > 0 && py >= _kGround - 0.5;
  double get ph => sliding ? 26.0 : 56.0;
  double get pw => sliding ? 46.0 : 30.0;
  Rect get playerRect =>
      Rect.fromLTWH(_kPlayerX - pw / 2, py - ph, pw, ph).deflate(4);
  double get missileSpeed => 300.0 + level * 6;

  void _tick(Duration elapsed) {
    double dt = (elapsed - _last).inMicroseconds / 1000000.0;
    _last = elapsed;
    if (dt <= 0) return;
    if (dt > 0.04) dt = 0.04;
    if (paused || over) return;
    _update(dt);
    if (mounted) setState(() {});
  }

  void _spawn() {
    final r = _rnd.nextDouble();
    int type;
    if (r < 0.45) {
      type = 0;
    } else if (r < 0.75) {
      type = 1;
    } else {
      type = 2;
    }
    final o = _Obs(_nextObs, type);
    obs.add(o);
    final spd = 230.0 + level * 14;
    final gap = spd *
        ((1.2 - level * 0.025) +
            _rnd.nextDouble() * (0.7 - level * 0.025));
    final gx = _nextObs + o.w + gap * 0.3;
    final high = _rnd.nextDouble() < 0.4;
    for (int i = 0; i < 4; i++) {
      gemList.add(_Gem(gx + i * 34.0, high ? _kGround - 120 : _kGround - 30));
      totalGems++;
    }
    _nextObs += o.w + gap;
  }

  void _fire({required bool missile}) {
    final sx = hx + 38;
    final sy = hy + 8;
    final dx = _kPlayerX - sx;
    final dy = (py - ph / 2) - sy;
    final d = max(1.0, sqrt(dx * dx + dy * dy));
    final sp = missile ? missileSpeed : 400.0 + level * 6;
    shots.add(_Shot(sx, sy, dx / d * sp, dy / d * sp, missile));
  }

  void _update(double dt) {
    time += dt;
    speed = 210 + level * 14 + (dist / goal).clamp(0.0, 1.0).toDouble() * 40;
    dist += speed * dt;

    if (invuln > 0) invuln -= dt;
    if (slideT > 0) slideT -= dt;
    vy += 1800 * dt;
    py += vy * dt;
    if (py >= _kGround) {
      py = _kGround;
      vy = 0;
    }

    while (_nextObs < dist + 560 && _nextObs < goal - 150) {
      _spawn();
    }
    obs.removeWhere((o) => o.x + o.w - dist < -60);
    gemList.removeWhere((g) => g.x - dist < -60 || g.taken);

    // helicopter attacks
    _fireT -= dt;
    if (_fireT <= 0) {
      _fireT = max(0.9, 2.0 - level * 0.07) / ch.heliSlow;
      _fire(missile: false);
    }
    _missileT -= dt;
    if (_missileT <= 0) {
      _missileT =
          max(4.0, 9.0 - level * 0.4) / ch.heliSlow + _rnd.nextDouble() * 2;
      if (level >= 2) _fire(missile: true);
    }

    final pcx = _kPlayerX;
    final pcy = py - ph / 2;
    for (final s in shots) {
      s.age += dt;
      if (s.missile && s.age < 1.0) {
        final dx = pcx - s.x;
        final dy = pcy - s.y;
        final d = sqrt(dx * dx + dy * dy);
        if (d > 1) {
          final k = min(1.0, dt * 3);
          s.vx += (dx / d * missileSpeed - s.vx) * k;
          s.vy += (dy / d * missileSpeed - s.vy) * k;
        }
      }
      s.x += s.vx * dt;
      s.y += s.vy * dt;
    }

    final pr = playerRect;

    // shots hit player
    if (invuln <= 0) {
      for (final s in shots) {
        final rad = s.missile ? 14.0 : 6.0;
        if (Rect.fromCircle(center: Offset(s.x, s.y), radius: rad)
            .overlaps(pr)) {
          s.dead = true;
          _hit();
          break;
        }
      }
    }
    shots.removeWhere((s) =>
        s.dead ||
        s.x < -60 ||
        s.x > vw + 80 ||
        s.y > _kGround + 10 ||
        s.y < -80);
    if (over) return;

    // obstacles
    if (invuln <= 0) {
      for (final o in obs) {
        if (o.rect(dist).deflate(4).overlaps(pr)) {
          _hit();
          break;
        }
      }
    }
    if (over) return;

    // diamonds
    final pr2 = pr.inflate(6);
    for (final g in gemList) {
      if (g.taken) continue;
      if (Rect.fromCircle(center: Offset(g.x - dist, g.y), radius: 12)
          .overlaps(pr2)) {
        g.taken = true;
        gemCount++;
      }
    }

    if (dist >= goal) _finish(true);
  }

  void _hit() {
    if (invuln > 0 || over) return;
    hits++;
    lives--;
    invuln = 1.6;
    if (lives <= 0) _finish(false);
  }

  void _finish(bool w) {
    if (over) return;
    over = true;
    won = w;
    _ticker.stop();
    int st = 0;
    if (w) {
      st = 1;
      if (hits == 0) st++;
      if (totalGems > 0 && gemCount >= totalGems * 0.6) st++;
    }
    stars = st;
    reward = gemCount + (w ? 10 + level * 2 : 0);
    final score = (dist / 10).floor() + gemCount * 10 + (w ? 500 : 0);
    Wallet.instance.finishLevel(
      level: level,
      score: score,
      reward: reward,
      won: w,
      stars: st,
    );
    if (mounted) setState(() {});
  }

  void _jump() {
    if (over || paused) return;
    if (py >= _kGround - 0.5) {
      vy = -640.0 * ch.jumpPower;
      slideT = 0;
    }
  }

  void _slide() {
    if (over || paused) return;
    if (py >= _kGround - 0.5) {
      slideT = 0.7;
    } else {
      vy = max(vy, 900.0);
    }
  }

  void _goNext() {
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => GameScreen(level: level + 1)));
  }

  void _retry() {
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => GameScreen(level: level)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(builder: (context, c) {
        final scale = c.maxHeight / _kViewH;
        vw = c.maxWidth / scale;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: (_) {
                  _acc = 0;
                  _swiped = false;
                },
                onVerticalDragUpdate: (d) {
                  if (_swiped) return;
                  _acc += d.delta.dy;
                  if (_acc < -10) {
                    _jump();
                    _swiped = true;
                  } else if (_acc > 10) {
                    _slide();
                    _swiped = true;
                  }
                },
                child: CustomPaint(painter: _GamePainter(this)),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back,
                              color: Colors.white),
                          style: IconButton.styleFrom(
                              backgroundColor: Colors.black54),
                        ),
                        const SizedBox(width: 8),
                        _pill(Icons.flag, Colors.white, 'Level $level'),
                        const Spacer(),
                        _pill(Icons.favorite, Colors.redAccent,
                            'x${lives < 0 ? 0 : lives}'),
                        const SizedBox(width: 6),
                        _pill(Icons.diamond, Colors.lightBlueAccent,
                            '$gemCount'),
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (dist / goal).clamp(0.0, 1.0).toDouble(),
                        minHeight: 6,
                        backgroundColor: Colors.black26,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (time < 2.5 && !over)
              const IgnorePointer(
                child: Align(
                  alignment: Alignment(0, -0.2),
                  child: Text(
                    'Swipe UP = Jump\nSwipe DOWN = Slide',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      shadows: [Shadow(blurRadius: 6, color: Colors.black)],
                    ),
                  ),
                ),
              ),
            if (over || paused) _overlay(),
          ],
        );
      }),
    );
  }

  Widget _pill(IconData icon, Color color, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
            : OutlinedButton(onPressed: onTap, child: Text(label)),
      ),
    );
  }

  Widget _overlay() {
    const ink = Color(0xFF111111);
    final String title = !over
        ? 'Paused'
        : (won ? 'Level $level Complete!' : 'Game Over');
    final List<Widget> kids = [
      Text(title,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.w900, color: ink)),
    ];
    if (over && won) {
      kids.add(const SizedBox(height: 10));
      kids.add(Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int s = 1; s <= 3; s++)
            Icon(s <= stars ? Icons.star : Icons.star_border,
                size: 34, color: const Color(0xFFFFB300)),
        ],
      ));
    }
    if (over) {
      kids.add(const SizedBox(height: 10));
      kids.add(Text('+$reward diamonds',
          style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.w800, color: ink)));
    }
    if (!over) {
      kids.add(_btn('Resume', () => setState(() => paused = false),
          main: true));
      kids.add(_btn('Levels', () => Navigator.of(context).pop()));
    } else if (won && level < kLevelCount) {
      kids.add(_btn('Next level', _goNext, main: true));
      kids.add(_btn('Retry', _retry));
      kids.add(_btn('Levels', () => Navigator.of(context).pop()));
    } else {
      kids.add(_btn('Retry', _retry, main: true));
      kids.add(_btn('Levels', () => Navigator.of(context).pop()));
    }
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: Container(
          width: 290,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(28)),
          child: Column(mainAxisSize: MainAxisSize.min, children: kids),
        ),
      ),
    );
  }
}

class _GamePainter extends CustomPainter {
  final _GameScreenState s;
  _GamePainter(this.s);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / _kViewH;
    final vw = size.width / scale;
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale, scale);

    final k = s.level % 3;
    _sky(canvas, vw, k);
    _hills(canvas, vw, k);
    _ground(canvas, vw, k);
    _finishLine(canvas, vw);
    for (final o in s.obs) {
      final sx = o.x - s.dist;
      if (sx > vw + 80 || sx < -100) continue;
      _obstacle(canvas, o);
    }
    _gems(canvas, vw);
    _heli(canvas);
    _player(canvas);
    for (final sh in s.shots) {
      _shot(canvas, sh);
    }
  }

  void _sky(Canvas canvas, double vw, int k) {
    final rect = Rect.fromLTWH(0, 0, vw, _kViewH);
    final p = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_skyTop[k], _skyBottom[k]],
      ).createShader(rect);
    canvas.drawRect(rect, p);
    if (k == 2) {
      final sp = Paint()..color = Colors.white;
      for (int i = 0; i < 30; i++) {
        canvas.drawCircle(
            Offset((i * 97.0) % vw, (i * 53.0) % 300), 1.4, sp);
      }
      canvas.drawCircle(
          Offset(vw * 0.75, 90), 26, Paint()..color = Colors.white70);
    } else {
      canvas.drawCircle(Offset(vw * 0.75, 90), 28,
          Paint()..color = const Color(0xFFFFF59D));
    }
    final cp = Paint()..color = Colors.white54;
    for (int i = 0; i < 5; i++) {
      final x = ((i * 190.0 - s.dist * 0.15) % (vw + 200)) - 100;
      final y = 200.0 + (i * 53) % 160;
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 90, height: 28), cp);
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x + 22, y - 10), width: 60, height: 26),
          cp);
    }
  }

  void _hills(Canvas canvas, double vw, int k) {
    final path = Path()..moveTo(0, _kGround);
    for (double x = 0; x <= vw + 20; x += 20) {
      path.lineTo(x, 450 + 25 * sin((x + s.dist * 0.3) / 60));
    }
    path.lineTo(vw + 20, _kGround);
    path.close();
    canvas.drawPath(path, Paint()..color = _hillColor[k]);
  }

  void _ground(Canvas canvas, double vw, int k) {
    canvas.drawRect(Rect.fromLTWH(0, _kGround, vw, _kViewH - _kGround),
        Paint()..color = _groundColor[k]);
    canvas.drawRect(
        Rect.fromLTWH(0, _kGround, vw, 8), Paint()..color = _grassColor[k]);
    final dp = Paint()..color = Colors.black26;
    for (int i = 0; i < 12; i++) {
      final x = (i * 70.0 - s.dist) % (vw + 70);
      canvas.drawRect(
          Rect.fromLTWH(x, _kGround + 30 + (i % 3) * 25, 30, 5), dp);
    }
  }

  void _finishLine(Canvas canvas, double vw) {
    final sx = s.goal - s.dist + _kPlayerX;
    if (sx > vw + 40 || sx < -40) return;
    final p = Paint();
    for (int row = 0; row < 12; row++) {
      for (int col = 0; col < 2; col++) {
        p.color = ((row + col) % 2 == 0) ? Colors.black : Colors.white;
        canvas.drawRect(
            Rect.fromLTWH(sx + col * 12.0, _kGround - 144 + row * 12.0, 12, 12),
            p);
      }
    }
    p.color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(sx - 4, _kGround - 160, 6, 160), p);
    p.color = const Color(0xFFD32F2F);
    canvas.drawRect(Rect.fromLTWH(sx + 2, _kGround - 160, 34, 20), p);
  }

  void _obstacle(Canvas canvas, _Obs o) {
    final r = o.rect(s.dist);
    final p = Paint();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF4E342E);
    if (o.type == 0) {
      p.color = const Color(0xFF8D6E63);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(4));
      canvas.drawRRect(rr, p);
      canvas.drawRRect(rr, line);
      canvas.drawLine(r.topLeft, r.bottomRight, line);
      canvas.drawLine(r.topRight, r.bottomLeft, line);
    } else if (o.type == 1) {
      p.color = const Color(0xFF90A4AE);
      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF37474F);
      for (int i = 0; i < 3; i++) {
        final a = r.left + i * (r.width / 3);
        final b = r.left + (i + 1) * (r.width / 3);
        final path = Path()
          ..moveTo(a, r.bottom)
          ..lineTo((a + b) / 2, r.top)
          ..lineTo(b, r.bottom)
          ..close();
        canvas.drawPath(path, p);
        canvas.drawPath(path, edge);
      }
    } else {
      p.color = const Color(0xFFD32F2F);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(8)), p);
      p.color = const Color(0xFFFFEB3B);
      for (int i = 0; i < 4; i++) {
        canvas.drawRect(
            Rect.fromLTWH(r.left + 8 + i * 16, r.top + 8, 8, r.height - 16),
            p);
      }
    }
  }

  void _gems(Canvas canvas, double vw) {
    final fill = Paint()..color = const Color(0xFF29B6F6);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white;
    for (final g in s.gemList) {
      if (g.taken) continue;
      final sx = g.x - s.dist;
      if (sx < -20 || sx > vw + 20) continue;
      final cy = g.y + 4 * sin(s.time * 5 + g.x);
      final path = Path()
        ..moveTo(sx, cy - 12)
        ..lineTo(sx + 10, cy)
        ..lineTo(sx, cy + 12)
        ..lineTo(sx - 10, cy)
        ..close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, edge);
    }
  }

  void _player(Canvas canvas) {
    if (s.invuln > 0 && ((s.invuln * 12).floor() % 2 == 0)) return;
    final body = s.ch.body;
    final acc = s.ch.accent;
    final p = Paint();
    final x = _kPlayerX;
    final y = s.py;

    if (s.sliding) {
      p.color = acc;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x - 28, y - 12, 24, 12), const Radius.circular(5)),
          p);
      p.color = body;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x - 18, y - 24, 40, 20), const Radius.circular(9)),
          p);
      canvas.drawCircle(Offset(x + 22, y - 16), 9, p);
      p.color = acc;
      canvas.drawRect(Rect.fromLTWH(x + 14, y - 21, 18, 3), p);
      return;
    }

    final onGround = s.py >= _kGround - 0.5;
    final swing = onGround ? sin(s.time * 16) * 9 : 6.0;
    // legs
    p.color = acc;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 11 + swing * 0.5, y - 19, 9, 19),
            const Radius.circular(3)),
        p);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 2 - swing * 0.5, y - 19, 9, 19),
            const Radius.circular(3)),
        p);
    // body
    p.color = body;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 14.5, y - 38, 29, 22), const Radius.circular(7)),
        p);
    // head
    canvas.drawCircle(Offset(x, y - 46), 9.5, p);
    // headband + belt
    p.color = acc;
    canvas.drawRect(Rect.fromLTWH(x - 9, y - 50, 18, 3), p);
    canvas.drawRect(Rect.fromLTWH(x - 14.5, y - 24, 29, 3), p);
    // eye
    canvas.drawCircle(Offset(x + 4, y - 45), 2.6, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(x + 5, y - 45), 1.2, Paint()..color = Colors.black);
  }

  void _heli(Canvas canvas) {
    final x = s.hx;
    final y = s.hy;
    final p = Paint();
    // tail boom
    p.color = const Color(0xFF455A64);
    canvas.drawRect(Rect.fromLTWH(x - 62, y - 4, 48, 8), p);
    // tail rotor
    p.color = const Color(0xFF263238);
    final th = 10 + 18 * sin(s.time * 30).abs();
    canvas.drawRect(Rect.fromCenter(center: Offset(x - 62, y), width: 4, height: th), p);
    // body
    p.color = const Color(0xFFB71C1C);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 74, height: 38), p);
    // window
    p.color = const Color(0xFF81D4FA);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(x + 16, y - 3), width: 28, height: 20),
        p);
    // gun
    p.color = const Color(0xFF212121);
    canvas.drawRect(Rect.fromLTWH(x + 34, y + 6, 14, 5), p);
    // mast + rotor
    canvas.drawRect(Rect.fromLTWH(x - 3, y - 26, 6, 10), p);
    final rl = 70 * (0.35 + 0.65 * sin(s.time * 28).abs());
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y - 28), width: rl * 2, height: 4),
            const Radius.circular(2)),
        p);
    // skids
    final sk = Paint()
      ..color = const Color(0xFF212121)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(x - 26, y + 24), Offset(x + 30, y + 24), sk);
    canvas.drawLine(Offset(x - 14, y + 16), Offset(x - 16, y + 24), sk);
    canvas.drawLine(Offset(x + 14, y + 16), Offset(x + 16, y + 24), sk);
  }

  void _shot(Canvas canvas, _Shot sh) {
    if (!sh.missile) {
      canvas.drawCircle(
          Offset(sh.x, sh.y), 6, Paint()..color = const Color(0xFFFF6F00));
      canvas.drawCircle(
          Offset(sh.x, sh.y), 3, Paint()..color = const Color(0xFFFFEB3B));
      return;
    }
    canvas.save();
    canvas.translate(sh.x, sh.y);
    canvas.rotate(atan2(sh.vy, sh.vx));
    final p = Paint();
    p.color = const Color(0xFFFF9800);
    canvas.drawRect(const Rect.fromLTWH(-28, -3, 12, 6), p);
    p.color = const Color(0xFFB0BEC5);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-16, -5, 32, 10), const Radius.circular(4)),
        p);
    p.color = const Color(0xFFD32F2F);
    final nose = Path()
      ..moveTo(16, -5)
      ..lineTo(26, 0)
      ..lineTo(16, 5)
      ..close();
    canvas.drawPath(nose, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GamePainter old) => true;
}
