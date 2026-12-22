import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  static bool sound = true;
  static bool music = true;
  static bool animations = true;

  /// 'en' for English, 'ml' for Malayalam
  static String language = 'en';

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    sound = p.getBool('set_sound') ?? true;
    music = p.getBool('set_music') ?? true;
    animations = p.getBool('set_animations') ?? true;
    language = p.getString('set_language') ?? 'en';
  }

  static Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('set_sound', sound);
    await p.setBool('set_music', music);
    await p.setBool('set_animations', animations);
    await p.setString('set_language', language);
  }
}
