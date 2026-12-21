import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/shirt_colors.dart';
import '../models/player_profile.dart';

class ProfileStorage {
  static const String _nameKey = 'profile_name';
  static const String _colorKey = 'profile_color';

  static Future<PlayerProfile?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_nameKey);
    final index = prefs.getInt(_colorKey);
    if (name == null || name.isEmpty) return null;
    if (index == null || index < 0 || index >= ShirtColors.all.length) {
      return null;
    }
    return PlayerProfile(name: name, colorIndex: index);
  }

  static Future<void> save(PlayerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, profile.name);
    await prefs.setInt(_colorKey, profile.colorIndex);
  }
}
