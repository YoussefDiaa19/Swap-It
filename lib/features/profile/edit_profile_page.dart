import 'package:flutter/material.dart';
import '../../core/theme/swap_colors.dart';
import '../../core/widgets/user_avatar.dart';
import '../auth/auth_validators.dart';
import '../auth/widgets/auth_text_field.dart';
import 'models/user_profile.dart';

/// Edit name, username, location and bio.
/// Pops with the updated [UserProfile] when saved.
class EditProfilePage extends StatefulWidget {
  final UserProfile user;

  const EditProfilePage({super.key, required this.user});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.user.fullName);
  late final _usernameController = TextEditingController(text: widget.user.username);
  late final _locationController = TextEditingController(text: widget.user.location);
  late final _bioController = TextEditingController(text: widget.user.bio);
  late final _emailController = TextEditingController(text: widget.user.email);

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _locationController.dispose();
    _bioController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    // TODO(supabase): update the `profiles` row instead of only popping.
    Navigator.pop(
      context,
      widget.user.copyWith(
        fullName: _nameController.text.trim(),
        username: _usernameController.text.trim().replaceFirst('@', ''),
        location: _locationController.text.trim(),
        bio: _bioController.text.trim(),
      ),
    );
  }

  void _changePhoto() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Photo upload will use Supabase Storage later.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          TextButton(
            onPressed: _save,
            style: TextButton.styleFrom(foregroundColor: SwapColors.ink),
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Column(
                children: [
                  UserAvatar(imageUrl: widget.user.avatarUrl, size: 88),
                  TextButton.icon(
                    onPressed: _changePhoto,
                    style: TextButton.styleFrom(foregroundColor: SwapColors.ink),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: const Text('Change photo'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              label: 'Full name',
              controller: _nameController,
              textInputAction: TextInputAction.next,
              validator: AuthValidators.required('Full name'),
            ),
            const SizedBox(height: 14),
            AuthTextField(
              label: 'Username',
              prefixText: '@',
              controller: _usernameController,
              textInputAction: TextInputAction.next,
              validator: AuthValidators.username,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              label: 'Email',
              controller: _emailController,
              enabled: false,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              label: 'Location',
              hint: 'City, Country',
              controller: _locationController,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              label: 'Bio',
              hint: 'What do you collect? What are you open to trading?',
              controller: _bioController,
              maxLines: 4,
              maxLength: 200,
              keyboardType: TextInputType.multiline,
            ),
          ],
        ),
      ),
    );
  }
}
