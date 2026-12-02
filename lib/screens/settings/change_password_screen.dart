import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../l10n/app_localizations.dart';
import '../../services/barom_api.dart';
import '../../themes/app_colors.dart';

/// The text shown when POST /change-password fails. Known validation errors get
/// a translated message; any other validation error shows the server's own text,
/// so the user never sees a bare "Something went wrong" for a fixable mistake.
String changePasswordErrorMessage(DioException e, AppLocalizations l10n) {
  final response = e.response;
  if (response == null) return l10n.checkConnectionTryAgain;

  final status = response.statusCode;
  final data = response.data is Map ? response.data as Map : const {};
  final serverMessage = data['message'] is String ? (data['message'] as String).trim() : '';

  if (status == 429) return l10n.tooManyAttemptsTryLater;
  // A server without the endpoint (older backend) answers 404 / 405.
  if (status == 404 || status == 405) return l10n.changePasswordUnavailable;
  if (status == 422) {
    final errors = data['errors'];
    if (errors is Map) {
      final current = errors['current_password'];
      if (current is List && current.isNotEmpty) {
        final text = current.first.toString();
        if (text == 'CURRENT_PASSWORD_INCORRECT' || text.toLowerCase().contains('incorrect')) {
          return l10n.currentPasswordIncorrect;
        }
        return text;
      }
      final password = errors['password'];
      if (password is List && password.isNotEmpty) {
        final text = password.first.toString();
        final lower = text.toLowerCase();
        if (lower.contains('confirmation')) return l10n.passwordsDoNotMatch;
        if (lower.contains('different')) return l10n.passwordMustBeDifferent;
        if (RegExp(r'at least \d+ characters').hasMatch(lower)) return l10n.passwordTooShort;
        return text;
      }
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) return value.first.toString();
      }
    }
    if (serverMessage.isNotEmpty) return serverMessage;
  }
  return l10n.somethingWentWrong;
}

/// Settings → Change password (POST /change-password).
/// Other devices are signed out by the server; this device stays signed in.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  static const _minLength = 8;

  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPasswords = false;
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Checks done on the phone first, so most mistakes don't need the network.
  String? _validate(AppLocalizations l10n) {
    if (_current.text.isEmpty || _new.text.isEmpty || _confirm.text.isEmpty) {
      return l10n.fillAllPasswordFields;
    }
    if (_new.text.length < _minLength) return l10n.passwordTooShort;
    if (_new.text != _confirm.text) return l10n.passwordsDoNotMatch;
    if (_new.text == _current.text) return l10n.passwordMustBeDifferent;
    return null;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    FocusScope.of(context).unfocus();

    final problem = _validate(l10n);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await BaromApi().dio.post('/change-password', data: {
        'current_password': _current.text,
        'password': _new.text,
        'password_confirmation': _confirm.text,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.passwordChanged)),
      );
      context.go('/settings');
    } on DioException catch (e) {
      if (mounted) setState(() => _error = changePasswordErrorMessage(e, l10n));
    } catch (_) {
      if (mounted) setState(() => _error = l10n.somethingWentWrong);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _field(TextEditingController controller, String label, {TextInputAction action = TextInputAction.next}) {
    return TextField(
      controller: controller,
      obscureText: !_showPasswords,
      enabled: !_isSubmitting,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: action,
      onSubmitted: action == TextInputAction.done ? (_) => _submit() : null,
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.changePassword)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field(_current, l10n.currentPassword),
            const SizedBox(height: 16),
            _field(_new, l10n.newPassword),
            const SizedBox(height: 16),
            _field(_confirm, l10n.confirmNewPassword, action: TextInputAction.done),
            const SizedBox(height: 8),
            Text(
              l10n.passwordRulesHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            CheckboxListTile(
              value: _showPasswords,
              onChanged: _isSubmitting ? null : (v) => setState(() => _showPasswords = v ?? false),
              title: Text(l10n.showPasswords),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(l10n.changePassword),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
