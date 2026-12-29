import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Reusable item image component supporting network URLs, local camera/gallery
/// file paths, and a clean placeholder fallback.
class SwapItemImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;

  const SwapItemImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.fallbackIcon = Icons.inventory_2_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    Widget imageWidget;

    // 1. Remote Supabase Storage / web image URL -> load over network with spinner.
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      imageWidget = Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildPlaceholderContainer(
            c,
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.subtle,
                ),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _buildFallback(c),
      );
    // 2. Local camera / gallery file path -> render directly from phone storage.
    } else if (imageUrl.isNotEmpty && !kIsWeb && File(imageUrl).existsSync()) {
      imageWidget = Image.file(
        File(imageUrl),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildFallback(c),
      );
    // 3. Empty or missing image -> show clean placeholder icon.
    } else {
      imageWidget = _buildFallback(c);
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageWidget,
      );
    }

    return imageWidget;
  }

  Widget _buildPlaceholderContainer(SwapPalette c, {required Widget child}) {
    return Container(
      width: width,
      height: height,
      color: c.fill,
      child: child,
    );
  }

  Widget _buildFallback(SwapPalette c) {
    return Container(
      width: width,
      height: height,
      color: c.fill,
      child: Center(
        child: Icon(
          fallbackIcon,
          size: 36,
          color: c.subtle,
        ),
      ),
    );
  }
}
