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
      invuln =
