import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../shared/widgets/app_button.dart';

class CustomerChangePasswordScreen extends StatefulWidget {
  const CustomerChangePasswordScreen({super.key});

  @override
  State<CustomerChangePasswordScreen> createState() =>
      _CustomerChangePasswordScreenState();
}

class _CustomerChangePasswordScreenState
    extends State<CustomerChangePasswordScreen> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _newFocus = FocusNode();
  final _confirmFocus = FocusNode();
  final _edited = <TextEditingController>{};
  bool _isSaving = false;
  String? _currentServerError;
  bool _confirmingExit = false;

  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _number = RegExp(r'\p{N}', unicode: true);
  static final _symbol = RegExp(r'[^\p{L}\p{N}]', unicode: true);

  bool get _hasInput =>
      _current.text.isNotEmpty ||
      _new.text.isNotEmpty ||
      _confirm.text.isNotEmpty;
  bool get _allRequired =>
      _current.text.trim().isNotEmpty &&
      _new.text.trim().isNotEmpty &&
      _confirm.text.trim().isNotEmpty;
  bool get _longEnough => _new.text.characters.length >= 8;
  // Same rule the server enforces: letters, numbers and a special symbol.
  bool get _hasNumberOrSymbol =>
      _letter.hasMatch(_new.text) &&
      _number.hasMatch(_new.text) &&
      _symbol.hasMatch(_new.text);
  bool get _isDifferent =>
      _current.text.trim().isNotEmpty &&
      _new.text.trim().isNotEmpty &&
      _new.text != _current.text;
  bool get _matches =>
      _new.text.trim().isNotEmpty && _new.text == _confirm.text;
  bool get _canUpdate =>
      _allRequired &&
      _longEnough &&
      _hasNumberOrSymbol &&
      _isDifferent &&
      _matches;

  String? get _newError {
    if (!_edited.contains(_new)) return null;
    if (_new.text.trim().isEmpty) return 'Enter your new password.';
    if (!_longEnough) return 'Use at least 8 characters.';
    if (!_hasNumberOrSymbol) {
      return 'Use letters, a number and a special symbol.';
    }
    if (_new.text == _current.text) return 'Use a different password.';
    return null;
  }

  String? get _confirmError {
    if (!_edited.contains(_confirm)) return null;
    if (_confirm.text.trim().isEmpty) return 'Confirm your new password.';
    if (!_matches) return 'Passwords do not match.';
    return null;
  }

  void _onChanged(TextEditingController controller) {
    setState(() {
      _edited.add(controller);
      if (controller == _current) _currentServerError = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    String message;
    var saved = false;
    try {
      await ProviderScope.containerOf(context, listen: false)
          .read(apiClientProvider)
          .put<void>(
            '/profiles/me/password',
            requiresAuth: true,
            data: {'currentPassword': _current.text, 'newPassword': _new.text},
          );
      saved = true;
      message = 'Password updated successfully.';
    } on AppException catch (e) {
      message = e.message.isNotEmpty
          ? e.message
          : 'Unable to update password. Please try again.';
    } catch (_) {
      message = 'Unable to update password. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (saved) {
        _current.clear();
        _new.clear();
        _confirm.clear();
        _edited.clear();
      } else if (message.toLowerCase().contains('current password')) {
        _currentServerError = message;
      }
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: NearFixCustomerText(message),
        ),
      );
    if (saved) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _leave() {
    FocusScope.of(context).unfocus();
    _current.clear();
    _new.clear();
    _confirm.clear();
    Navigator.of(context).pop();
  }

  Future<void> _requestBack() async {
    if (_confirmingExit) return;
    if (!_hasInput) {
      _leave();
      return;
    }
    _confirmingExit = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const NearFixCustomerText('Discard entered passwords?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const NearFixCustomerText('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const NearFixCustomerText('Discard'),
          ),
        ],
      ),
    );
    _confirmingExit = false;
    if (mounted && discard == true) _leave();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: !_hasInput,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8F5),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFAF8F5),
          foregroundColor: AppTheme.darkNavy,
          flexibleSpace: SafeArea(
            bottom: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: Semantics(
                  header: true,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: NearFixCustomerText(
                      'Change Password',
                      style: TextStyle(
                        color: AppTheme.darkNavy,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          leading: IconButton(
            tooltip: context.customerLabel('Back'),
            onPressed: _requestBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 14),
                    _PasswordField(
                      label: 'Current Password',
                      icon: Icons.lock_outline_rounded,
                      controller: _current,
                      onEditingComplete: _newFocus.requestFocus,
                      error:
                          _edited.contains(_current) &&
                              _current.text.trim().isEmpty
                          ? 'Enter your current password.'
                          : _currentServerError,
                      onChanged: (_) => _onChanged(_current),
                    ),
                    const SizedBox(height: 14),
                    _PasswordField(
                      label: 'New Password',
                      icon: Icons.key_rounded,
                      controller: _new,
                      focusNode: _newFocus,
                      onEditingComplete: _confirmFocus.requestFocus,
                      onChanged: (_) => _onChanged(_new),
                      error: _newError,
                    ),
                    const SizedBox(height: 14),
                    _PasswordField(
                      label: 'Confirm New Password',
                      icon: Icons.check_circle_outline_rounded,
                      controller: _confirm,
                      focusNode: _confirmFocus,
                      onChanged: (_) => _onChanged(_confirm),
                      error: _confirmError,
                      inputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: 18),
                    _buildRequirements(),
                    const SizedBox(height: 20),
                    AppButton.gradient(
                      key: const ValueKey('customer_update_password'),
                      text: context.customerLabel('Update Password'),
                      fitText: true,
                      onPressed: _canUpdate && !_isSaving ? _submit : null,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _leave,
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.darkNavy,
                      ),
                      child: const NearFixCustomerText('Cancel'),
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

  Widget _buildRequirements() {
    final requirements = [
      ('All three fields are required', _allRequired),
      ('At least 8 characters', _longEnough),
      ('Letters, a number and a special symbol', _hasNumberOrSymbol),
      ('Different from the current password', _isDifferent),
      ('Matches the confirmation password', _matches),
    ];
    return Card(
      margin: EdgeInsets.zero,
      color: const Color(0xFFFFF1E7),
      elevation: 1,
      shadowColor: const Color(0x180F172A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const NearFixCustomerText(
              'Password Requirements',
              style: TextStyle(
                color: AppTheme.darkNavy,
                fontWeight: FontWeight.w800,
              ),
            ),
            for (final (requirement, satisfied) in requirements)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(
                      satisfied
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      semanticLabel: context.customerLabel(
                        satisfied ? 'Satisfied' : 'Required',
                      ),
                      size: 17,
                      color: satisfied
                          ? const Color(0xFF16803C)
                          : const Color(0xFF936242),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NearFixCustomerText(
                        requirement,
                        style: const TextStyle(color: AppTheme.darkNavy),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.label,
    required this.icon,
    required this.controller,
    required this.onChanged,
    required this.error,
    this.focusNode,
    this.onEditingComplete,
    this.inputAction = TextInputAction.next,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? error;
  final FocusNode? focusNode;
  final VoidCallback? onEditingComplete;
  final TextInputAction inputAction;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14));
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      obscureText: _obscure,
      // Stops the browser from filling in the saved (current) password:
      // every field here must be typed by the user.
      autofillHints: const [AutofillHints.newPassword],
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      textInputAction: widget.inputAction,
      onEditingComplete: widget.onEditingComplete,
      onChanged: widget.onChanged,
      style: const TextStyle(color: AppTheme.darkNavy),
      decoration: InputDecoration(
        labelText: context.customerLabel(widget.label),
        labelStyle: const TextStyle(color: AppTheme.darkNavy),
        filled: true,
        fillColor: Colors.white,
        border: border,
        enabledBorder: border.copyWith(
          borderSide: const BorderSide(color: Color(0xFFE7E1DA)),
        ),
        errorText: widget.error == null
            ? null
            : context.customerLabel(widget.error!),
        errorMaxLines: 2,
        prefixIcon: Icon(widget.icon, color: AppTheme.darkNavy),
        suffixIcon: IconButton(
          tooltip:
              '${context.customerLabel(_obscure ? 'Show' : 'Hide')} '
              '${context.customerLabel(widget.label).toLowerCase()}',
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }
}
