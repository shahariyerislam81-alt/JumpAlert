import 'package:flutter/material.dart';
import '../services/wallet.dart';
import '../services/theme_controller.dart';
import 'game_screen.dart';

class LevelsScreen extends StatelessWidget {
  const LevelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Levels')),
      body: ListenableBuilder(
        listenable: Wallet.instance,
        builder: (context, _) {
          final w = Wallet.instance;
          final c = Theme.of(context).colorScheme;
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.9,
            ),
            itemCount: kLevelCount,
            itemBuilder: (_, i) {
              final lv = i + 1;
              final open = lv <= w.unlockedLevel;
              final stars = w.levelStars[lv];
              return GestureDetector(
                onTap: () {
                  if (!open) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Finish the previous level first')),
                    );
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => GameScreen(level: lv)),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: open ? c.primaryContainer : cardColor(context),
                    borderRadius: BorderRadius.circular(22),
                    border:
                        Border.all(color: c.onSurface.withOpacity(0.15)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (open)
                        Text('$lv',
                            style: const TextStyle(
                                fontSize: 30, fontWeight: FontWeight.w900))
                      else
                        Icon(Icons.lock,
                            size: 30, color: c.onSurface.withOpacity(0.5)),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int s = 1; s <= 3; s++)
                            Icon(
                              s <= stars ? Icons.star : Icons.star_border,
                              size: 18,
                              color: const Color(0xFFFFB300),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
