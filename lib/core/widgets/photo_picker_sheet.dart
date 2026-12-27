import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/swap_colors.dart';

/// Prompts the user to pick a photo from the device Camera or Photo Gallery.
///
/// Returns the picked local file path (via [XFile.path]), or `null` if cancelled
/// or unavailable.
Future<String?> showPhotoSourceSheet(BuildContext context) async {
  final c = context.swapColors;
  final messenger = ScaffoldMessenger.of(context);
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final sheetColors = ctx.swapColors;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add Photo',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: sheetColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: sheetColors.fill,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    color: sheetColors.ink,
                  ),
                ),
                title: Text(
                  'Take Photo with Camera',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: sheetColors.ink,
                  ),
                ),
                subtitle: Text(
                  'Use your device camera',
                  style: TextStyle(fontSize: 12, color: sheetColors.muted),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: sheetColors.fill,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: sheetColors.ink,
                  ),
                ),
                title: Text(
                  'Choose from Gallery',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: sheetColors.ink,
                  ),
                ),
                subtitle: Text(
                  'Pick an existing image from your device',
                  style: TextStyle(fontSize: 12, color: sheetColors.muted),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (source == null) return null;

  try {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 85,
    );
    return picked?.path;
  } on PlatformException catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            e.message ?? 'Camera or photo library access was denied.',
          ),
        ),
      );
    return null;
  } catch (_) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Could not open camera or gallery on this device.'),
        ),
      );
    return null;
  }
}
