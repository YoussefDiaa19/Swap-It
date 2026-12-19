import 'package:flutter/material.dart';
import '../../core/data/egypt_locations.dart';
import '../../core/state/auth_provider.dart';
import '../../core/state/provider_ext.dart';
import '../../core/theme/swap_colors.dart';

/// Mandatory location setup screen shown right after login (and on every
/// subsequent app launch) until the user saves their City & Area in Egypt.
class LocationSetupPage extends StatefulWidget {
  const LocationSetupPage({super.key});

  @override
  State<LocationSetupPage> createState() => _LocationSetupPageState();
}

class _LocationSetupPageState extends State<LocationSetupPage> {
  String? _selectedCity;
  String? _selectedArea;
  bool _saving = false;
  String? _errorText;

  List<String> get _areasForSelectedCity =>
      _selectedCity == null ? const [] : (egyptCitiesAndAreas[_selectedCity] ?? const []);

  Future<void> _saveLocation() async {
    if (_selectedCity == null || _selectedArea == null) {
      setState(() {
        _errorText = 'Please select both your city and area to continue.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    final auth = maybeRead<AuthProvider>(context);
    final formatted = formatEgyptLocation(_selectedArea!, _selectedCity!);
    final ok = await auth?.saveLocation(formatted) ?? true;

    if (!mounted) return;
    setState(() {
      _saving = false;
      if (!ok) {
        _errorText = auth?.errorMessage ?? 'Could not save location. Try again.';
      }
    });
  }

  Future<void> _signOut() async {
    await maybeRead<AuthProvider>(context)?.signOut();
  }

  InputDecoration _dropdownDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 14, color: SwapColors.subtle),
      filled: true,
      fillColor: SwapColors.fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SwapColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SwapColors.border),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(
                          color: SwapColors.fill,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.location_on_outlined,
                          size: 26,
                          color: SwapColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'My Location',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: SwapColors.ink,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Choose your city and area in Egypt so nearby traders know where you can swap. Setting your location is required before browsing or listing.',
                      style: TextStyle(
                        fontSize: 14,
                        color: SwapColors.muted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_errorText != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          _errorText!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: SwapColors.danger,
                          ),
                        ),
                      ),
                    ],
                    const Text(
                      'City / Governorate',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCity,
                      isExpanded: true,
                      decoration: _dropdownDecoration('Select your city'),
                      items: egyptCities
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (city) {
                        setState(() {
                          _selectedCity = city;
                          _selectedArea = null;
                          _errorText = null;
                        });
                      },
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Area / District',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SwapColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey('area_$_selectedCity'),
                      initialValue: _selectedArea,
                      isExpanded: true,
                      decoration: _dropdownDecoration(
                        _selectedCity == null
                            ? 'Select a city first'
                            : 'Select your area',
                      ),
                      items: _areasForSelectedCity
                          .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                          .toList(),
                      onChanged: _selectedCity == null
                          ? null
                          : (area) {
                              setState(() {
                                _selectedArea = area;
                                _errorText = null;
                              });
                            },
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _saveLocation,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SwapColors.ink,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save & Continue',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _saving ? null : _signOut,
                      style: TextButton.styleFrom(
                        foregroundColor: SwapColors.muted,
                      ),
                      child: const Text('Use a different account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
