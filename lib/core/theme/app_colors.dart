import 'package:flutter/material.dart';

/// Cartoon color palette from `Path Pals screens.html` design system.
abstract final class AppColors {
  /// Primary amber gold (`#FFB000`) — Play, Next, Start/Goal, level nodes.
  static const Color primary = Color(0xFFFFB000);

  /// Secondary jungle green (`#2E8B57`) — map bg, game land tiles, toggles.
  static const Color secondary = Color(0xFF2E8B57);

  /// Dark forest green (`#1F6B43`) — foliage & depth accents.
  static const Color forestDark = Color(0xFF1F6B43);

  /// Light meadow green (`#A8D672`) — foreground hills & garden highlights.
  static const Color meadowLight = Color(0xFFA8D672);

  /// Sky background soft blue (`#BFE3F2`).
  static const Color skyBackground = Color(0xFFBFE3F2);

  /// Water tile bright blue (`#7FC4F0`).
  static const Color waterTile = Color(0xFF7FC4F0);

  /// Deep water accent (`#2F6FDE`).
  static const Color waterDeep = Color(0xFF2F6FDE);

  /// Accent orange (`#FF8A3D`) — warmth / highlight accents.
  static const Color accent = Color(0xFFFF8A3D);

  /// Warm sand / trail fill (`#F6D3A0`).
  static const Color trailSand = Color(0xFFF6D3A0);

  /// Golden path road & map trail (`#E9B95F`).
  static const Color sandPath = Color(0xFFE9B95F);

  /// Warm coin gold highlight (`#FFD466`).
  static const Color coinHighlight = Color(0xFFFFD466);

  /// Wood signboard brown (`#B86B35`).
  static const Color woodSign = Color(0xFFB86B35);

  /// Dark wood shadow/detail (`#8A4B2A`).
  static const Color woodDark = Color(0xFF8A4B2A);

  /// Action red (`#C93A20`) — Go!, Reset, lion hazard accents.
  static const Color danger = Color(0xFFC93A20);

  /// Deep ink navy (`#14213D`) — primary text, thick outlines, solid shadows.
  static const Color textDark = Color(0xFF14213D);

  /// Pure white card, pill, and button surface (`#FFFFFF`).
  static const Color surface = Color(0xFFFFFFFF);

  /// Deep ink cartoon outline (`#14213D`).
  static const Color outline = Color(0xFF14213D);

  /// Muted sage-grey for locked/disabled states (`#B9C6BC`).
  static const Color lockedSurface = Color(0xFFB9C6BC);

  /// Crisp solid bottom shadow (`#14213D`).
  static const Color buttonShadow = Color(0xFF14213D);
}
