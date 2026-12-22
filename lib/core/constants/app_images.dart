import 'dart:ui';
import '../../models/role.dart';

/// A part (rectangle) of a bigger image file.
/// [sheetW] and [sheetH] are the reference size of the whole file,
/// and [region] is measured on that size.
class Sprite {
  final String asset;
  final double sheetW;
  final double sheetH;
  final Rect region;

  const Sprite({
    required this.asset,
    required this.sheetW,
    required this.sheetH,
    required this.region,
  });
}

class AppImages {
  static const String dir = 'assets/images/';

  // A: round game logo (app icon)
  static const String appIcon =
      '${dir}file_00000000b620820b84cdda23ea2ce559.png';

  // B: M-star logo (splash screen)
  static const String muzzLogo =
      '${dir}file_00000000a1e0820b9233eae5de8f1717.png';

  // C: title logo
  static const String titleLogoFile =
      '${dir}file_00000000821482a7898d2347641082a3.png';

  // D: 10 role portraits
  static const String rolesSheet =
      '${dir}file_0000000052d081f8bb5a4f8922b2bf2b.png';

  // E: caught / escaped banners
  static const String resultSheet =
      '${dir}file_000000007ec48211bb47357da768fe8c.png';

  // ---------- Title logo (1536 x 1024, empty margins removed) ----------
  static const Sprite titleLogo = Sprite(
    asset: titleLogoFile,
    sheetW: 1536,
    sheetH: 1024,
    region: Rect.fromLTRB(135, 16, 1496, 1008),
  );

  // ---------- Result banners (1536 x 1024) ----------
  static const Sprite caught = Sprite(
    asset: resultSheet,
    sheetW: 1536,
    sheetH: 1024,
    region: Rect.fromLTRB(320, 0, 1220, 530),
  );

  static const Sprite escaped = Sprite(
    asset: resultSheet,
    sheetW: 1536,
    sheetH: 1024,
    region: Rect.fromLTRB(110, 520, 1430, 1024),
  );

  // ---------- Role portraits (1774 x 887, 5 columns x 2 rows) ----------
  static const Sprite _kallan = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(0, 0, 360, 445),
  );
  static const Sprite _police = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(360, 0, 706, 445),
  );
  static const Sprite _raja = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(706, 0, 1060, 445),
  );
  static const Sprite _manthri = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(1060, 0, 1415, 445),
  );
  static const Sprite _rani = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(1415, 0, 1774, 445),
  );
  static const Sprite _pattalam = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(0, 442, 350, 887),
  );
  static const Sprite _doctor = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(350, 442, 702, 887),
  );
  static const Sprite _judge = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(702, 442, 1076, 887),
  );
  static const Sprite _praja1 = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(1076, 442, 1423, 887),
  );
  static const Sprite _praja2 = Sprite(
    asset: rolesSheet,
    sheetW: 1774,
    sheetH: 887,
    region: Rect.fromLTRB(1423, 442, 1774, 887),
  );

  static Sprite roleSprite(Role role, {int variant = 0}) {
    switch (role) {
      case Role.kallan:
        return _kallan;
      case Role.police:
        return _police;
      case Role.raja:
        return _raja;
      case Role.manthri:
        return _manthri;
      case Role.rani:
        return _rani;
      case Role.pattalam:
        return _pattalam;
      case Role.doctor:
        return _doctor;
      case Role.judge:
        return _judge;
      case Role.praja:
        return variant == 0 ? _praja1 : _praja2;
    }
  }
}
