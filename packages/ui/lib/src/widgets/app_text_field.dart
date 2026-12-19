import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum AppTextFieldSize { small, medium, large }

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.validator,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.showCounter = true,
    this.prefixIcon,
    this.suffixIcon,
    this.enabled = true,
    this.inputFormatters,
    this.autofillHints,
    this.textInputAction,
    this.size = AppTextFieldSize.large,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final FormFieldValidator<String>? validator;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final bool showCounter;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool enabled;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final AppTextFieldSize size;

  @override
  Widget build(BuildContext context) {
    final height = switch (size) {
      AppTextFieldSize.small => 40.0,
      AppTextFieldSize.medium => 48.0,
      AppTextFieldSize.large => 64.0,
    };
    final field = TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      maxLines: obscureText ? 1 : maxLines,
      minLines: obscureText ? 1 : minLines,
      maxLength: maxLength,
      enabled: enabled,
      inputFormatters: inputFormatters,
      autofillHints: autofillHints,
      textInputAction: textInputAction,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      autofocus: autofocus,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: showCounter ? null : '',
        errorText: errorText,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        isDense: size == AppTextFieldSize.large ? null : true,
        contentPadding:
            size == AppTextFieldSize.large
                ? null
                : const EdgeInsets.symmetric(horizontal: 12),
        prefixIconConstraints:
            size == AppTextFieldSize.large
                ? null
                : BoxConstraints(minWidth: height, minHeight: height),
        suffixIconConstraints:
            size == AppTextFieldSize.large
                ? null
                : BoxConstraints(minWidth: height, minHeight: height),
      ),
    );
    if (size == AppTextFieldSize.large ||
        errorText != null ||
        validator != null) {
      return field;
    }
    return SizedBox(height: height, child: field);
  }
}
