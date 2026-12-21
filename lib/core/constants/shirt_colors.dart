import 'package:flutter/material.dart';

class ShirtColor {
  final String name;
  final Color color;
  const ShirtColor(this.name, this.color);
}

class ShirtColors {
  static const List<ShirtColor> all = [
    ShirtColor('Red', Color(0xFFE5484D)),
    ShirtColor('Blue', Color(0xFF3E8BFF)),
    ShirtColor('Green', Color(0xFF30A46C)),
    ShirtColor('Yellow', Color(0xFFF5C542)),
    ShirtColor('Purple', Color(0xFF8E4EC6)),
    ShirtColor('Orange', Color(0xFFF76B15)),
    ShirtColor('Pink', Color(0xFFE93D82)),
    ShirtColor('Teal', Color(0xFF12A594)),
    ShirtColor('Cyan', Color(0xFF05A2C2)),
    ShirtColor('White', Color(0xFFEDEDED)),
  ];
}
