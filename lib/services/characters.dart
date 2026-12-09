import 'package:flutter/material.dart';
import 'char_painter.dart';

/// A runner character. Higher price = better skills.
class GameChar {
  final String name;
  final int price;
  final Color body;
  final Color accent;
  final int extraLives; // extra hits survived
  final double jumpPower; // 1.0 = normal
  final double heliSlow; // 1.0 = normal, 0.8 = running speed is slower
  final String skill;
  final CharLook look;

  const GameChar({
    required this.name,
    required this.price,
    required this.body,
    required this.accent,
    required this.extraLives,
    required this.jumpPower,
    required this.heliSlow,
    required this.skill,
    required this.look,
  });
}

const List<GameChar> kCharacters = [
  GameChar(
    name: 'Rookie',
    price: 0,
    body: Color(0xFF42A5F5),
    accent: Color(0xFF1565C0),
    extraLives: 0,
    jumpPower: 1.0,
    heliSlow: 1.0,
    skill: 'Free starter',
    look: CharLook(
      skin: Color(0xFFFFCC99),
      hair: Color(0xFF6D4C41),
      shirt: Color(0xFF42A5F5),
      pants: Color(0xFF283593),
      accent: Color(0xFFE53935),
      accessory: CharAccessory.cap,
    ),
  ),
  GameChar(
    name: 'Scout',
    price: 100,
    body: Color(0xFF66BB6A),
    accent: Color(0xFF2E7D32),
    extraLives: 0,
    jumpPower: 1.1,
    heliSlow: 1.0,
    skill: 'Jump +10%',
    look: CharLook(
      skin: Color(0xFFE8B088),
      hair: Color(0xFFD84315),
      shirt: Color(0xFF66BB6A),
      pants: Color(0xFF5D4037),
      accent: Color(0xFF37474F),
      hairStyle: CharHair.ponytail,
      accessory: CharAccessory.glasses,
    ),
  ),
  GameChar(
    name: 'Ninja',
    price: 250,
    body: Color(0xFF424242),
    accent: Color(0xFFE53935),
    extraLives: 0,
    jumpPower: 1.15,
    heliSlow: 0.92,
    skill: 'Jump +15%, calmer speed',
    look: CharLook(
      skin: Color(0xFFFFD1A4),
      hair: Color(0xFF176B87),
      shirt: Color(0xFF176B87),
      pants: Color(0xFF16213E),
      accent: Color(0xFFFFC93C),
      accessory: CharAccessory.mask,
    ),
  ),
  GameChar(
    name: 'Ranger',
    price: 500,
    body: Color(0xFFFFA726),
    accent: Color(0xFFE65100),
    extraLives: 1,
    jumpPower: 1.15,
    heliSlow: 0.92,
    skill: '1 extra life',
    look: CharLook(
      skin: Color(0xFFC68642),
      hair: Color(0xFF2E1B10),
      shirt: Color(0xFFFFA726),
      pants: Color(0xFF33691E),
      accent: Color(0xFF8D5524),
      accessory: CharAccessory.hat,
    ),
  ),
  GameChar(
    name: 'Knight',
    price: 800,
    body: Color(0xFF90A4AE),
    accent: Color(0xFF37474F),
    extraLives: 1,
    jumpPower: 1.2,
    heliSlow: 0.88,
    skill: '1 extra life, higher jump',
    look: CharLook(
      skin: Color(0xFFFFDBB5),
      hair: Color(0xFFFFCA28),
      shirt: Color(0xFF1E88E5),
      pants: Color(0xFF455A64),
      accent: Color(0xFFB0BEC5),
      accessory: CharAccessory.helmet,
      armor: true,
    ),
  ),
  GameChar(
    name: 'Phantom',
    price: 1200,
    body: Color(0xFF7E57C2),
    accent: Color(0xFF311B92),
    extraLives: 2,
    jumpPower: 1.2,
    heliSlow: 0.85,
    skill: '2 extra lives',
    look: CharLook(
      skin: Color(0xFFD7CCF5),
      hair: Color(0xFFECEFF1),
      shirt: Color(0xFF7E57C2),
      pants: Color(0xFF311B92),
      accent: Color(0xFF00E5FF),
      accessory: CharAccessory.hood,
      cape: true,
    ),
  ),
  GameChar(
    name: 'Titan',
    price: 1800,
    body: Color(0xFFEF5350),
    accent: Color(0xFFB71C1C),
    extraLives: 2,
    jumpPower: 1.25,
    heliSlow: 0.8,
    skill: '2 extra lives, calm speed',
    look: CharLook(
      skin: Color(0xFF8D5524),
      hair: Color(0xFF212121),
      shirt: Color(0xFFD32F2F),
      pants: Color(0xFF212121),
      accent: Color(0xFFFFB300),
      hairStyle: CharHair.spiky,
      accessory: CharAccessory.headband,
      armor: true,
    ),
  ),
  GameChar(
    name: 'Legend',
    price: 2500,
    body: Color(0xFFFFD54F),
    accent: Color(0xFFFF6F00),
    extraLives: 3,
    jumpPower: 1.3,
    heliSlow: 0.75,
    skill: '3 extra lives, best skills',
    look: CharLook(
      skin: Color(0xFFFFCC99),
      hair: Color(0xFFFF6F00),
      shirt: Color(0xFFFFD54F),
      pants: Color(0xFF4E342E),
      accent: Color(0xFFC62828),
      hairStyle: CharHair.spiky,
      accessory: CharAccessory.crown,
      armor: true,
      cape: true,
    ),
  ),
];
