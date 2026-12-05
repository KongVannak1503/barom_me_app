import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../l10n/app_localizations.dart';
import '../../services/barom_api.dart';
import '../../themes/app_colors.dart';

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

  String _messageFor(DioException e, AppLocalizations l10n) {
    final status = e.response?.statusCode;
    if (status == 429) return l10n.tooManyAttemptsTryLater;
    if (status == 422) {
      final errors = (e.response?.data is Map) ? (e.response!.data as Map)['errors'] : null;
      if (errors is Map) {
        if (errors.containsKey('current_password')) return l10n.currentPasswordIncorrect;
        final password = errors['password'];
        if (password is List && password.isNotEmpty) {
          final text = password.first.toString().toLowerCase();
          if (text.contains('confirmation')) return l10n.passwordsDoNotMatch;
          if (text.contains('different')) return l10n.passwordMustBeDifferent;
          return l10n.passwordTooShort;
        }
      }
    }
    if (e.response == null) return l10n.checkConnectionTryAgain;
    return l10n.somethingWentWrong;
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
      if (mounted) setState(() => _error = _messageFor(e, l10n));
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
