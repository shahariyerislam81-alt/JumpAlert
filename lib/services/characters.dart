import 'package:flutter/material.dart';

/// A runner character. Higher price = better skills.
class GameChar {
  final String name;
  final int price;
  final Color body;
  final Color accent;
  final int extraLives; // extra hits survived
  final double jumpPower; // 1.0 = normal
  final double heliSlow; // 1.0 = normal, 0.8 = helicopter is slower
  final String skill;

  const GameChar({
    required this.name,
    required this.price,
    required this.body,
    required this.accent,
    required this.extraLives,
    required this.jumpPower,
    required this.heliSlow,
    required this.skill,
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
  ),
  GameChar(
    name: 'Ninja',
    price: 250,
    body: Color(0xFF424242),
    accent: Color(0xFFE53935),
    extraLives: 0,
    jumpPower: 1.15,
    heliSlow: 0.92,
    skill: 'Jump +15%, helicopter slower',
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
  ),
  GameChar(
    name: 'Titan',
    price: 1800,
    body: Color(0xFFEF5350),
    accent: Color(0xFFB71C1C),
    extraLives: 2,
    jumpPower: 1.25,
    heliSlow: 0.8,
    skill: '2 extra lives, slow helicopter',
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
  ),
];
