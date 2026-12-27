import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/swap_colors.dart';

/// Reusable user avatar supporting network URLs, local camera/gallery paths,
/// and a clean fallback icon.
class UserAvatar extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final Border? border;

  const UserAvatar({
    super.key,
    this.imageUrl,
    this.size = 34,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final path = imageUrl?.trim() ?? '';
    Widget content;

    if (path.startsWith('http://') || path.startsWith('https://')) {
      content = Image.network(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildFallback(c),
      );
    } else if (path.isNotEmpty && !kIsWeb && File(path).existsSync()) {
      content = Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildFallback(c),
      );
    } else {
      content = _buildFallback(c);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.fill,
        shape: BoxShape.circle,
        border: border ?? Border.all(color: c.border, width: 1.2),
      ),
      child: ClipOval(child: content),
    );
  }

  Widget _buildFallback(SwapPalette c) {
    return Icon(
      Icons.person_rounded,
      size: size * 0.65,
      color: c.inkSoft,
    );
  }
}
