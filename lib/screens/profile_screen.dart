import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/wallet.dart';
import '../services/theme_controller.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _snack(BuildContext c, String m) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickPhoto(BuildContext context) async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 80,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      Wallet.instance.setAvatar(bytes);
    } catch (_) {
      if (context.mounted) _snack(context, 'Could not open the gallery');
    }
  }

  void _photoMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(context);
              },
            ),
            if (Wallet.instance.avatar != null)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remove photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  Wallet.instance.setAvatar(null);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _editName(BuildContext context) {
    showDialog(context: context, builder: (_) => const _NameDialog());
  }

  @override
  Widget build(BuildContext context) {
    final w = Wallet.instance;
    return ListenableBuilder(
      listenable: w,
      builder: (context, _) {
        final c = Theme.of(context).colorScheme;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: c.primaryContainer,
                  borderRadius: BorderRadius.circular(28)),
              child: Row(children: [
                GestureDetector(
                  onTap: () => _photoMenu(context),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundImage:
                            w.avatar != null ? MemoryImage(w.avatar!) : null,
                        child: w.avatar == null
                            ? const Icon(Icons.person, size: 36)
                            : null,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: c.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.camera_alt,
                              size: 14, color: c.onPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          child: Text(w.playerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w900)),
                        ),
                        if (w.premiumBadge) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.verified,
                              size: 22, color: Color(0xFF1DA1F2)),
                        ],
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () => _editName(context),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.edit, size: 18),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        Text('UID: ${w.uid}',
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: w.uid));
                            _snack(context, 'UID copied');
                          },
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.copy, size: 18),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            _tile(context, Icons.badge, 'Change UID',
                'Get a new UID by reinstalling the app', () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Change your UID'),
                  content: const Text(
                      'Your UID is created when the app is first opened on '
                      'this phone. To get a new UID, uninstall the app and '
                      'install it again from Google Play.\n\n'
                      'Note: diamonds, characters and level progress on this '
                      'phone will be reset too.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('OK')),
                  ],
                ),
              );
            }),
            _tile(context, Icons.card_giftcard, 'Daily Rewards',
                w.canClaimDaily
                    ? 'Claim today\'s reward (7-day streak)'
                    : 'Come back tomorrow! Streak: ${w.streak}/7', () {
              final r = w.claimDaily();
              _snack(context, r > 0 ? '+$r diamonds!' : 'Already claimed today');
            }),
            _tile(context, Icons.group, 'Referrals', 'Coming soon', () {
              _snack(context, 'Referrals will be added soon');
            }),
            _tile(context, Icons.workspace_premium, 'Buy Badge',
                '100 Diamonds per badge', () {
              if (w.diamonds < 100) {
                _snack(context, 'Not enough diamonds');
              } else {
                w.buyBadge();
                _snack(context, 'Badge purchased!');
              }
            }),
            _tile(
                context,
                Icons.verified,
                'Premium Badge',
                w.premiumBadge
                    ? 'Unlocked (cosmetic only)'
                    : 'Unlock for 999 Diamonds (cosmetic only)', () {
              if (w.premiumBadge) return;
              if (w.diamonds < 999) {
                _snack(context, 'Not enough diamonds');
              } else {
                w.buyPremiumBadge();
                _snack(context, 'Premium badge unlocked!');
              }
            }),
            _tile(context, Icons.attach_money, 'Purchase History',
                'See all your purchase records', () {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const _HistoryScreen()));
            }),
          ],
        );
      },
    );
  }

  Widget _tile(BuildContext context, IconData i, String t, String s,
          VoidCallback f) =>
      Card(
        elevation: 0,
        color: cardColor(context),
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.15)),
        ),
        child: ListTile(
          leading: Icon(i),
          title: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(s),
          trailing: const Icon(Icons.arrow_forward),
          onTap: f,
        ),
      );
}

class _HistoryScreen extends StatelessWidget {
  const _HistoryScreen();
  @override
  Widget build(BuildContext context) {
    final h = Wallet.instance.history;
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase History')),
      body: h.isEmpty
          ? const Center(child: Text('No purchases yet'))
          : ListView(
              children: [for (final e in h) ListTile(title: Text(e))],
            ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: Wallet.instance.playerName);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit name'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLength: 16,
        decoration: const InputDecoration(hintText: 'Your name'),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            Wallet.instance.setPlayerName(_ctrl.text);
            Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
