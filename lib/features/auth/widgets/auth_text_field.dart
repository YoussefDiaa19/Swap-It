import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Grey, borderless text field with a small uppercase label on top,
/// matching the "EMAIL / PASSWORD" inputs in the Sign In mockup.
///
/// Also reused by the Edit Profile form so all forms look the same.
class AuthTextField extends StatefulWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onFieldSubmitted;

  /// Optional widget shown at the right of the label (e.g. "Forgot?").
  final Widget? labelTrailing;
  final String? prefixText;
  final int maxLines;
  final int? maxLength;
  final bool enabled;

  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.autofillHints,
    this.onFieldSubmitted,
    this.labelTrailing,
    this.prefixText,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  bool _obscured = true;

  OutlineInputBorder _border([Color? color]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: color == null
          ? BorderSide.none
          : BorderSide(color: color, width: 1.2),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              widget.label.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: SwapColors.inkSoft,
                letterSpacing: 0.6,
              ),
            ),
            const Spacer(),
            if (widget.labelTrailing != null) widget.labelTrailing!,
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controller,
          enabled: widget.enabled,
          obscureText: widget.isPassword && _obscured,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          validator: widget.validator,
          autofillHints: widget.autofillHints,
          onFieldSubmitted: widget.onFieldSubmitted,
          maxLines: widget.isPassword ? 1 : widget.maxLines,
          maxLength: widget.maxLength,
          style: const TextStyle(fontSize: 15, color: SwapColors.ink),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: const TextStyle(color: SwapColors.subtle, fontSize: 15),
            prefixText: widget.prefixText,
            prefixStyle: const TextStyle(color: SwapColors.muted, fontSize: 15),
            filled: true,
            fillColor: SwapColors.fill,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            border: _border(),
            enabledBorder: _border(),
            disabledBorder: _border(),
            focusedBorder: _border(SwapColors.ink),
            errorBorder: _border(SwapColors.danger),
            focusedErrorBorder: _border(SwapColors.danger),
            suffixIcon: widget.isPassword
                ? IconButton(
                    tooltip: _obscured ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: SwapColors.muted,
                    ),
                    onPressed: () => setState(() => _obscured = !_obscured),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
