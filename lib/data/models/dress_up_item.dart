import 'package:flutter/foundation.dart';

/// Slot types for Dress Up accessories (`Path Pals screens.html` Screen 09).
enum AccessorySlot { head, face, neck }

/// Immutable Dress Up shop item definition matching Screen 09 JS.
@immutable
class DressUpItem {
  const DressUpItem({
    required this.name,
    required this.price,
    required this.slot,
  });

  final String name;
  final int price;
  final AccessorySlot slot;

  bool get isHeadwear => slot == AccessorySlot.head;

  static const String partyHat = 'Party hat';
  static const String crown = 'Crown';
  static const String cap = 'Cap';
  static const String glasses = 'Glasses';
  static const String bowTie = 'Bow tie';
  static const String flower = 'Flower';

  static const List<DressUpItem> catalog = [
    DressUpItem(name: flower, price: 100, slot: AccessorySlot.head),
    DressUpItem(name: glasses, price: 700, slot: AccessorySlot.face),
    DressUpItem(name: bowTie, price: 1000, slot: AccessorySlot.neck),
    DressUpItem(name: cap, price: 1500, slot: AccessorySlot.head),
    DressUpItem(name: partyHat, price: 2200, slot: AccessorySlot.head),
    DressUpItem(name: crown, price: 3000, slot: AccessorySlot.head),
  ];

  static DressUpItem? byName(String name) {
    for (final item in catalog) {
      if (item.name == name) return item;
    }
    return null;
  }
}
