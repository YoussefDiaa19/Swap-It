import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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
    final path = imageUrl?.trim() ?? '';
    Widget content;

    if (path.startsWith('http://') || path.startsWith('https://')) {
      content = Image.network(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
      );
    } else if (path.isNotEmpty && !kIsWeb && File(path).existsSync()) {
      content = Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
      );
    } else {
      content = _buildFallback();
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFE5E7EB),
        shape: BoxShape.circle,
        border: border ?? Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
      ),
      child: ClipOval(child: content),
    );
  }

  Widget _buildFallback() {
    return Icon(
      Icons.person_rounded,
      size: size * 0.65,
      color: const Color(0xFF4B5563),
    );
  }
}
