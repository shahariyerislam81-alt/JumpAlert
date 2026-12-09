import 'package:flutter/material.dart';
import '../services/wallet.dart';
import '../services/characters.dart';
import '../services/theme_controller.dart';
import 'levels_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _snack(BuildContext c, String m) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Wallet.instance,
      builder: (context, _) {
        final w = Wallet.instance;
        final c = Theme.of(context).colorScheme;
        final ch = kCharacters[w.selectedChar];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: c.primaryContainer,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                children: [
                  const Icon(Icons.directions_run, size: 64),
                  const SizedBox(height: 8),
                  const Text('Jump Alert',
                      style: TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  const Text(
                    'Run, jump, slide and dodge the helicopter!',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LevelsScreen())),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('PLAY',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _card(
              context,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: ch.body,
                      shape: BoxShape.circle,
                      border: Border.all(color: ch.accent, width: 3),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Character: ${ch.name}',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                        Text(ch.skill,
                            style: TextStyle(
                                fontSize: 13,
                                color: c.onSurface.withOpacity(0.7))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              context,
              child: Row(
                children: [
                  const Icon(Icons.card_giftcard),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      w.canClaimDaily
                          ? 'Daily reward is ready!'
                          : 'Come back tomorrow! Streak: ${w.streak}/7',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  FilledButton(
                    onPressed: w.canClaimDaily
                        ? () {
                            final r = w.claimDaily();
                            _snack(context,
                                r > 0 ? '+$r diamonds!' : 'Already claimed');
                          }
                        : null,
                    child: const Text('Claim'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              context,
              child: Row(
                children: [
                  const Icon(Icons.flag),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Next level: ${w.unlockedLevel} / $kLevelCount',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _card(BuildContext context, {required Widget child}) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.onSurface.withOpacity(0.15)),
      ),
      child: child,
    );
  }
}
