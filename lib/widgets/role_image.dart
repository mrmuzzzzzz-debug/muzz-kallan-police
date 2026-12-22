import 'package:flutter/material.dart';
import '../core/constants/app_images.dart';
import '../models/role.dart';
import 'sprite_image.dart';

/// The portrait of a role. [variant] only matters for Praja (0 = Praja 1, 1 = Praja 2).
class RoleImage extends StatelessWidget {
  final Role role;
  final int variant;
  final double width;

  const RoleImage({
    super.key,
    required this.role,
    this.variant = 0,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SpriteImage(
      sprite: AppImages.roleSprite(role, variant: variant),
      width: width,
    );
  }
}
