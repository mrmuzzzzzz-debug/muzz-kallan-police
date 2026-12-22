import 'package:flutter/material.dart';
import '../core/constants/app_images.dart';

class SpriteImage extends StatelessWidget {
  final Sprite sprite;
  final double width;

  const SpriteImage({super.key, required this.sprite, required this.width});

  @override
  Widget build(BuildContext context) {
    final scale = width / sprite.region.width;
    final height = sprite.region.height * scale;
    final fullW = sprite.sheetW * scale;
    final fullH = sprite.sheetH * scale;
    return SizedBox(
      width: width,
      height: height,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: fullW,
          maxWidth: fullW,
          minHeight: fullH,
          maxHeight: fullH,
          child: Transform.translate(
            offset: Offset(
              -sprite.region.left * scale,
              -sprite.region.top * scale,
            ),
            child: Image.asset(
              sprite.asset,
              width: fullW,
              height: fullH,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}
