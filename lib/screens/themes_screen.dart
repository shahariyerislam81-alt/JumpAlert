import 'package:flutter/material.dart';
import '../services/theme_controller.dart';
import '../services/wallet.dart';
import '../services/characters.dart';
import '../services/char_painter.dart';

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
      padding: const EdgeInsets.all(16),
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
      action = const FilledButton(
        onPressed: null,
        child: FittedBox(child: Text('Selected')),
      );
    } else if (owned) {
      action = OutlinedButton(
        onPressed: () => w.selectChar(id),
        child: const FittedBox(child: Text('Select')),
      );
    } else {
      action = FilledButton(
        onPressed: () => _buy(context, id),
        child: FittedBox(child: Text('\u{1F48E} ${ch.price}')),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? c.primary : c.onSurface.withOpacity(0.12),
          width: selected ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 84,
            decoration: BoxDecoration(
              color: ch.body.withOpacity(0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: CustomPaint(painter: CharPreviewPainter(ch.look)),
          ),
          const SizedBox(width: 10),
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
