import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/themes/app_typography.dart';
import '../../../../core/themes/soju_colors.dart';
import '../../../widgets/feedback/field_error_card.dart';

/// Medan isian formulir auth dengan ikon Cupertino, tombol intip sandi opsional,
/// dan [FieldErrorCard] kustom pengganti pesan error bawaan Flutter.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.scale,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.onToggleObscure,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.onFieldSubmitted,
    this.onChanged,
    this.enabled = true,
  });

  final double scale;
  final TextEditingController controller;
  final String hint;
  final IconData icon;

  /// Menyembunyikan isi medan (untuk sandi).
  final bool obscure;

  /// Aksi tombol mata di sisi kanan medan.
  final VoidCallback? onToggleObscure;

  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: controller.text,
      validator: (String? _) => validator?.call(controller.text),
      builder: (FormFieldState<String> field) {
        final bool hasError =
            field.hasError && (field.errorText?.isNotEmpty ?? false);
        final OutlineInputBorder baseBorder = OutlineInputBorder(
          borderRadius: BorderRadius.circular(14 * scale),
          borderSide: BorderSide(
            color: hasError ? const Color(0xFFDC2626) : SojuColors.border,
            width: (hasError ? 1.4 : 1.2) * scale,
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: controller,
              obscureText: obscure,
              enabled: enabled,
              keyboardType: keyboardType,
              textInputAction: textInputAction,
              autofillHints: autofillHints,
              inputFormatters: inputFormatters,
              onFieldSubmitted: onFieldSubmitted,
              onChanged: (String value) {
                field.didChange(value);
                if (field.hasError) {
                  field.validate();
                }
                onChanged?.call(value);
              },
              style: TextStyle(
                fontFamily: AppTypography.family,
                fontSize: 16 * scale,
                fontWeight: FontWeight.w400,
                color: SojuColors.ink,
              ),
              cursorColor: SojuColors.primary,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: SojuColors.surface,
                hintText: hint,
                hintStyle: TextStyle(
                  fontFamily: AppTypography.family,
                  fontSize: 16 * scale,
                  fontWeight: FontWeight.w400,
                  color: SojuColors.inputHint,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 4 * scale,
                  vertical: 16 * scale,
                ),
                prefixIcon: Padding(
                  padding: EdgeInsets.only(
                    left: 16 * scale,
                    right: 12 * scale,
                  ),
                  child: Icon(
                    icon,
                    size: 19 * scale,
                    color: hasError
                        ? const Color(0xFFDC2626)
                        : SojuColors.fieldIcon,
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
                suffixIcon: onToggleObscure == null
                    ? null
                    : IconButton(
                        onPressed: onToggleObscure,
                        icon: Icon(
                          obscure
                              ? CupertinoIcons.eye_slash
                              : CupertinoIcons.eye,
                          size: 19 * scale,
                          color: SojuColors.fieldIcon,
                        ),
                        tooltip: obscure
                            ? 'Tampilkan sandi'
                            : 'Sembunyikan sandi',
                      ),
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
                border: baseBorder,
                enabledBorder: baseBorder,
                disabledBorder: baseBorder,
                focusedBorder: baseBorder.copyWith(
                  borderSide: BorderSide(
                    color:
                        hasError ? const Color(0xFFDC2626) : SojuColors.primary,
                    width: 1.6 * scale,
                  ),
                ),
              ),
            ),
            if (hasError) FieldErrorCard(message: field.errorText),
          ],
        );
      },
    );
  }
}
