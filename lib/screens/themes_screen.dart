import 'package:flutter/material.dart';
import '../services/theme_controller.dart';
import '../services/wallet.dart';
import '../services/characters.dart';

class ThemesScreen extends StatelessWidget {
  const ThemesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ThemeController.instance, Wallet.instance]),
      builder: (context, _) {
        final t = ThemeController.instance;
        final w = Wallet.instance;
        final c = Theme.of(context).colorScheme;
        final trackColor =
            t.dark ? const Color(0xFF2A2F3A) : const Color(0xFFF1F1F1);

        Widget modeButton(String label, IconData icon, bool selected,
            VoidCallback onTap) {
          return Expanded(
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  color: selected ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: selected ? c.onPrimary : c.primary),
                    const SizedBox(width: 10),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: selected ? c.onPrimary : c.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor(context),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: c.onSurface.withOpacity(0.15)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Display Mode',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ),
                      // 4 small color dots: tap to change the whole app color
                      for (int i = 0; i < kThemeColors.length; i++)
                        GestureDetector(
                          onTap: () => t.setColor(i),
                          child: Container(
                            width: 30,
                            height: 30,
                            margin: const EdgeInsets.only(left: 10),
                            decoration: BoxDecoration(
                              color: kThemeColors[i],
                              shape: BoxShape.circle,
                              border: t.colorIndex == i
                                  ? Border.all(color: c.onSurface, width: 3)
                                  : null,
                            ),
                            child: t.colorIndex == i
                                ? const Icon(Icons.check,
                                    size: 16, color: Colors.white)
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        modeButton('Light', Icons.palette, !t.dark,
                            () => t.setDark(false)),
                        modeButton('Dark', Icons.nightlight_round, t.dark,
                            () => t.setDark(true)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                      onPressed: () => t.reset(),
                      child: const Text('Reset Theme',
                          style: TextStyle(fontSize: 17)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _charStore(context, w),
          ],
        );
      },
    );
  }

  Widget _charStore(BuildContext context, Wallet w) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: c.onSurface.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Character Store',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              Text('\u{1F48E} ${w.diamonds}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 4),
          Text('Better character = better skills.',
              style: TextStyle(color: c.onSurface.withOpacity(0.65))),
          const SizedBox(height: 12),
          for (int i = 0; i < kCharacters.length; i++) _charRow(context, w, i),
        ],
      ),
    );
  }

  Widget _charRow(BuildContext context, Wallet w, int id) {
    final c = Theme.of(context).colorScheme;
    final ch = kCharacters[id];
    final owned = w.ownedChars.contains(id);
    final selected = w.selectedChar == id;

    Widget action;
    if (selected) {
      action = FilledButton.tonal(
        onPressed: null,
        child: const Text('Selected'),
      );
    } else if (owned) {
      action = OutlinedButton(
        onPressed: () => w.selectChar(id),
        child: const Text('Select'),
      );
    } else {
      action = FilledButton(
        onPressed: () => _buy(context, id),
        child: Text('\u{1F48E} ${ch.price}'),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: ch.body.withOpacity(0.18),
              borderRadius: BorderRadius.circular(18),
              border: selected ? Border.all(color: c.primary, width: 2) : null,
            ),
            alignment: Alignment.center,
            child: _CharIcon(body: ch.body, accent: ch.accent, size: 48),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ch.name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(ch.skill,
                    style: TextStyle(
                        fontSize: 12.5,
                        color: c.onSurface.withOpacity(0.7))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 98, height: 40, child: action),
        ],
      ),
    );
  }

  Future<void> _buy(BuildContext context, int id) async {
    final w = Wallet.instance;
    final ch = kCharacters[id];
    final messenger = ScaffoldMessenger.of(context);
    if (w.diamonds < ch.price) {
      messenger.showSnackBar(SnackBar(
          content: Text(
              'Not enough diamonds (need ${ch.price - w.diamonds} more)')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Buy ${ch.name}?'),
        content: Text('${ch.price} diamonds\n${ch.skill}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Buy')),
        ],
      ),
    );
    if (ok == true && w.buyChar(id)) {
      messenger.showSnackBar(
          SnackBar(content: Text('${ch.name} unlocked and selected!')));
    }
  }
}

/// Small runner figure drawn with code (no image files needed).
class _CharIcon extends StatelessWidget {
  final Color body;
  final Color accent;
  final double size;
  const _CharIcon(
      {required this.body, required this.accent, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CharPainter(body, accent)),
    );
  }
}

class _CharPainter extends CustomPainter {
  final Color body;
  final Color accent;
  _CharPainter(this.body, this.accent);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final p = Paint()..style = PaintingStyle.fill;

    // legs
    p.color = accent;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.30, h * 0.66, w * 0.15, h * 0.30),
            Radius.circular(w * 0.05)),
        p);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.55, h * 0.66, w * 0.15, h * 0.30),
            Radius.circular(w * 0.05)),
        p);

    // body
    p.color = body;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.24, h * 0.34, w * 0.52, h * 0.38),
            Radius.circular(w * 0.12)),
        p);

    // head
    canvas.drawCircle(Offset(w * 0.5, h * 0.20), w * 0.17, p);

    // headband
    p.color = accent;
    canvas.drawRect(Rect.fromLTWH(w * 0.34, h * 0.15, w * 0.32, h * 0.05), p);

    // belt
    canvas.drawRect(Rect.fromLTWH(w * 0.24, h * 0.55, w * 0.52, h * 0.05), p);
  }

  @override
  bool shouldRepaint(covariant _CharPainter old) =>
      old.body != body || old.accent != accent;
}
