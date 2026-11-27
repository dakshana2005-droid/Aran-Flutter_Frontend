import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';

/// Standardized, accessible text form field with integrated password visibility toggle.
class AppTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String? initialValue;
  final String? label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final Widget? prefixIcon;
  final Widget? prefix;
  final Widget? suffixIcon;
  final bool isPassword;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final int maxLines;
  final int? minLines;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldSetter<String>? onSaved;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;

  const AppTextField({
    super.key,
    this.controller,
    this.initialValue,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.prefix,
    this.suffixIcon,
    this.isPassword = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.onSaved,
    this.inputFormatters,
    this.focusNode,
    this.autofillHints,
  });

  /// Factory for a phone number field with customizable country code prefix.
  factory AppTextField.phone({
    Key? key,
    TextEditingController? controller,
    String? initialValue,
    String label = 'Phone Number',
    String hintText = '77 123 4567',
    String? helperText,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
    FocusNode? focusNode,
    String countryCode = '+94',
  }) {
    return AppTextField(
      key: key,
      controller: controller,
      initialValue: initialValue,
      label: label,
      hintText: hintText,
      helperText: helperText,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      focusNode: focusNode,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10),
      ],
      prefixIcon: const Icon(
        Icons.phone_outlined,
        color: AppColors.secondaryText,
      ),
      prefix: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: Text(
          '$countryCode ',
          style: const TextStyle(
            color: AppColors.primaryText,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  /// Factory for an email address field.
  factory AppTextField.email({
    Key? key,
    TextEditingController? controller,
    String? initialValue,
    String label = 'Email Address',
    String hintText = 'name@example.com',
    String? helperText,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
    FocusNode? focusNode,
  }) {
    return AppTextField(
      key: key,
      controller: controller,
      initialValue: initialValue,
      label: label,
      hintText: hintText,
      helperText: helperText,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      focusNode: focusNode,
      prefixIcon: const Icon(
        Icons.email_outlined,
        color: AppColors.secondaryText,
      ),
    );
  }

  /// Factory for a password input field with show/hide toggle.
  factory AppTextField.password({
    Key? key,
    TextEditingController? controller,
    String label = 'Password',
    String hintText = 'Enter your password',
    String? helperText,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
    FocusNode? focusNode,
    TextInputAction textInputAction = TextInputAction.done,
  }) {
    return AppTextField(
      key: key,
      controller: controller,
      label: label,
      hintText: hintText,
      helperText: helperText,
      isPassword: true,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: textInputAction,
      autofillHints: const [AutofillHints.password],
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      focusNode: focusNode,
      prefixIcon: const Icon(
        Icons.lock_outline,
        color: AppColors.secondaryText,
      ),
    );
  }

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  void _toggleObscure() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget? effectiveSuffix = widget.suffixIcon;

    if (widget.isPassword) {
      effectiveSuffix = IconButton(
        icon: Icon(
          _obscureText
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
          color: AppColors.secondaryText,
          size: 20,
        ),
        tooltip: _obscureText ? 'Show password' : 'Hide password',
        onPressed: _toggleObscure,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
        ],
        TextFormField(
          controller: widget.controller,
          initialValue: widget.initialValue,
          obscureText: _obscureText,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          autofocus: widget.autofocus,
          maxLines: widget.isPassword ? 1 : widget.maxLines,
          minLines: widget.minLines,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onFieldSubmitted,
          onSaved: widget.onSaved,
          inputFormatters: widget.inputFormatters,
          focusNode: widget.focusNode,
          autofillHints: widget.autofillHints,
          style: const TextStyle(
            fontSize: 15,
            color: AppColors.primaryText,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: widget.hintText,
            helperText: widget.helperText,
            errorText: widget.errorText,
            prefixIcon: widget.prefixIcon,
            prefix: widget.prefix,
            suffixIcon: effectiveSuffix,
          ),
        ),
      ],
    );
  }
}
