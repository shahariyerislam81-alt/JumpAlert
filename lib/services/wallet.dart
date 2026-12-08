import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'characters.dart';

/// Number of levels in the game.
const int kLevelCount = 15;

/// Holds diamonds, badges and stats.
///
/// NOTE: this stores data on the phone (SharedPreferences) so the app works
/// out of the box. Before real launch, move diamonds to a server (Firebase)
/// and verify purchase tokens there, otherwise users can tamper with it.
class Wallet extends ChangeNotifier {
  Wallet._();
  static final Wallet instance = Wallet._();

  late SharedPreferences _p;

  int diamonds = 0;
  int badges = 0;
  int highScore = 0;
  int gamesPlayed = 0;
  int themeIndex = 0;
  int streak = 0;
  bool premiumBadge = false;
  String lastDaily = '';
  List<String> history = [];

  /// Name and photo chosen by the player. Stored on this phone only.
  String playerName = 'Player';
  Uint8List? avatar;

  /// Random player id. It is created on first launch and is stored on the
  /// phone only, so uninstalling and reinstalling the app gives a new one.
  String uid = '';
  int unlockedLevel = 1;
  List<int> levelStars = List.filled(kLevelCount + 1, 0); // index 1..15
  Set<int> ownedChars = {0};
  int selectedChar = 0;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    diamonds = _p.getInt('diamonds') ?? 0;
    badges = _p.getInt('badges') ?? 0;
    highScore = _p.getInt('highScore') ?? 0;
    gamesPlayed = _p.getInt('gamesPlayed') ?? 0;
    themeIndex = _p.getInt('themeIndex') ?? 0;
    streak = _p.getInt('streak') ?? 0;
    premiumBadge = _p.getBool('premiumBadge') ?? false;
    lastDaily = _p.getString('lastDaily') ?? '';
    history = _p.getStringList('history') ?? [];
    playerName = _p.getString('playerName') ?? 'Player';
    final av = _p.getString('avatarB64') ?? '';
    avatar = null;
    if (av.isNotEmpty) {
      try {
        avatar = base64Decode(av);
      } catch (_) {
        avatar = null;
      }
    }

    uid = _p.getString('uid') ?? '';
    if (uid.isEmpty) {
      final r = Random.secure();
      uid = '${1 + r.nextInt(9)}${List.generate(7, (_) => r.nextInt(10)).join()}';
      _p.setString('uid', uid);
    }
    unlockedLevel =
        (_p.getInt('unlockedLevel') ?? 1).clamp(1, kLevelCount).toInt();
    levelStars = List.filled(kLevelCount + 1, 0);
    final st = (_p.getString('levelStars') ?? '').split(',');
    for (int i = 0; i < st.length && i < levelStars.length; i++) {
      levelStars[i] = int.tryParse(st[i]) ?? 0;
    }
    final owned = _p.getStringList('ownedChars');
    ownedChars = owned == null
        ? {0}
        : owned.map((e) => int.tryParse(e) ?? 0).toSet();
    ownedChars.add(0);
    ownedChars.removeWhere((e) => e < 0 || e >= kCharacters.length);
    selectedChar = _p.getInt('selectedChar') ?? 0;
    if (!ownedChars.contains(selectedChar)) selectedChar = 0;
  }

  void _save() {
    _p.setInt('diamonds', diamonds);
    _p.setInt('badges', badges);
    _p.setInt('highScore', highScore);
    _p.setInt('gamesPlayed', gamesPlayed);
    _p.setInt('themeIndex', themeIndex);
    _p.setInt('streak', streak);
    _p.setBool('premiumBadge', premiumBadge);
    _p.setString('lastDaily', lastDaily);
    _p.setStringList('history', history);
    _p.setString('playerName', playerName);
    _p.setInt('unlockedLevel', unlockedLevel);
    _p.setString('levelStars', levelStars.join(','));
    _p.setStringList('ownedChars', ownedChars.map((e) => '$e').toList());
    _p.setInt('selectedChar', selectedChar);
    notifyListeners();
  }

  /// Sets the player name (1-16 characters).
  void setPlayerName(String n) {
    n = n.trim();
    if (n.isEmpty) return;
    if (n.length > 16) n = n.substring(0, 16);
    playerName = n;
    _save();
  }

  /// Sets or removes (null) the profile photo.
  void setAvatar(Uint8List? bytes) {
    avatar = bytes;
    if (bytes == null) {
      _p.remove('avatarB64');
    } else {
      _p.setString('avatarB64', base64Encode(bytes));
    }
    notifyListeners();
  }

  void addDiamonds(int n) {
    diamonds += n;
    _save();
  }

  bool spend(int n) {
    if (diamonds < n) return false;
    diamonds -= n;
    _save();
    return true;
  }

  void buyBadge() {
    if (spend(100)) {
      badges += 1;
      _save();
    }
  }

  void buyPremiumBadge() {
    if (!premiumBadge && spend(999)) {
      premiumBadge = true;
      _save();
    }
  }

  /// Called once when a level ends (won or lost).
  void finishLevel({
    required int level,
    required int score,
    required int reward,
    required bool won,
    required int stars,
  }) {
    gamesPlayed += 1;
    if (score > highScore) highScore = score;
    diamonds += reward;
    if (won) {
      if (stars > levelStars[level]) levelStars[level] = stars;
      if (level >= unlockedLevel && level < kLevelCount) {
        unlockedLevel = level + 1;
      }
    }
    _save();
  }

  /// Buys a character with diamonds and selects it. Returns false if it fails.
  bool buyChar(int id) {
    if (id < 0 || id >= kCharacters.length) return false;
    if (ownedChars.contains(id)) return false;
    if (!spend(kCharacters[id].price)) return false;
    ownedChars.add(id);
    selectedChar = id;
    _save();
    return true;
  }

  void selectChar(int id) {
    if (!ownedChars.contains(id)) return;
    selectedChar = id;
    _save();
  }

  void setTheme(int i) {
    themeIndex = i;
    _save();
  }

  void addHistory(String line) {
    history.insert(0, line);
    _save();
  }

  bool get canClaimDaily => lastDaily != _today();

  /// Returns diamonds given (0 if already claimed today).
  int claimDaily() {
    if (!canClaimDaily) return 0;
    final yesterday = _dateKey(DateTime.now().subtract(const Duration(days: 1)));
    streak = (lastDaily == yesterday) ? streak + 1 : 1;
    if (streak > 7) streak = 1;
    lastDaily = _today();
    final reward = 5 * streak;
    diamonds += reward;
    _save();
    return reward;
  }

  String _today() => _dateKey(DateTime.now());
  String _dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';
}
