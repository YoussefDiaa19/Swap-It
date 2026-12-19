import 'package:flutter/material.dart';
import '../../core/data/egypt_locations.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';
import '../../core/widgets/photo_picker_sheet.dart';
import '../../core/widgets/user_avatar.dart';
import '../auth/auth_validators.dart';
import '../auth/widgets/auth_text_field.dart';
import 'models/user_profile.dart';

/// Edit name, username, location, bio, and profile photo (via Camera/Gallery).
/// Validates unique username against Supabase when connected.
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
  late final _bioController = TextEditingController(text: widget.user.bio);
  late final _emailController = TextEditingController(text: widget.user.email);
  String? _selectedCity;
  String? _selectedArea;
  String? _avatarPath;
  String? _errorText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _avatarPath = widget.user.avatarUrl;
    final (city, area) = parseEgyptLocation(widget.user.location);
    _selectedCity = city;
    _selectedArea = area;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCity == null || _selectedArea == null) {
      setState(() {
        _errorText = 'Please select your city and area.';
      });
      return;
    }

    final cleanUsername =
        _usernameController.text.trim().replaceFirst('@', '').toLowerCase();
    final updated = widget.user.copyWith(
      fullName: _nameController.text.trim(),
      username: cleanUsername,
      avatarUrl: _avatarPath,
      location: formatEgyptLocation(_selectedArea!, _selectedCity!),
      bio: _bioController.text.trim(),
    );

    final auth = maybeRead<AuthProvider>(context);
    if (auth == null) {
      Navigator.pop(context, updated);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final taken = await auth.isUsernameTaken(cleanUsername);
    if (!mounted) return;
    if (taken) {
      setState(() {
        _isSaving = false;
        _errorText =
            'Username @$cleanUsername is already taken by another trader. Please pick a unique username.';
      });
      return;
    }

    final ok = await auth.updateProfile(updated);
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _isSaving = false;
        _errorText =
            auth.errorMessage ?? 'Could not save profile. Please try again.';
      });
      return;
    }

    setState(() => _isSaving = false);
    Navigator.pop(context, auth.currentUser);
  }

  Future<void> _changePhoto() async {
    final pickedPath = await showPhotoSourceSheet(context);
    if (pickedPath != null && mounted) {
      setState(() => _avatarPath = pickedPath);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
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
            if (_errorText != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  _errorText!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: SwapColors.danger,
                  ),
                ),
              ),
            ],
            Center(
              child: Column(
                children: [
                  UserAvatar(imageUrl: _avatarPath, size: 88),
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
            const Text(
              'City / Governorate',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SwapColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedCity,
              isExpanded: true,
              decoration: InputDecoration(
                hintText: 'Select city',
                filled: true,
                fillColor: SwapColors.fill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SwapColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SwapColors.border),
                ),
              ),
              items: egyptCities
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (c) => setState(() {
                _selectedCity = c;
                _selectedArea = null;
              }),
            ),
            const SizedBox(height: 14),
            const Text(
              'Area / District',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SwapColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              key: ValueKey('edit_area_$_selectedCity'),
              initialValue: _selectedArea,
              isExpanded: true,
              decoration: InputDecoration(
                hintText: _selectedCity == null
                    ? 'Select a city first'
                    : 'Select area',
                filled: true,
                fillColor: SwapColors.fill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SwapColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SwapColors.border),
                ),
              ),
              items: (_selectedCity == null
                      ? const <String>[]
                      : (egyptCitiesAndAreas[_selectedCity] ?? const <String>[]))
                  .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                  .toList(),
              onChanged: _selectedCity == null
                  ? null
                  : (a) => setState(() => _selectedArea = a),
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
