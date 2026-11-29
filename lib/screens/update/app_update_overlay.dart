import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../../services/app_update_service.dart';
import '../../services/barom_api.dart';

/// Shown above everything when the server says this version must update.
class UpdateRequiredScreen extends StatefulWidget {
  const UpdateRequiredScreen({super.key, required this.info});

  final AppUpdateInfo info;

  @override
  State<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends State<UpdateRequiredScreen> {
  bool _checking = false;

  Future<void> _checkAgain() async {
    setState(() => _checking = true);
    // Clears this screen if the server now accepts this version.
    await AppUpdateService.check(BaromApi().dio);
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final info = widget.info;
    final hasLink = info.downloadUrl.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.system_update, size: 72, color: theme.colorScheme.primary),
                const SizedBox(height: 24),
                Text(
                  l10n.updateRequiredTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  info.message.isNotEmpty ? info.message : l10n.updateRequiredBody,
                  style: theme.textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                if (info.latestVersion.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${AppUpdateService.version} → ${info.latestVersion}',
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
                  ),
                ],
                const SizedBox(height: 32),
                if (hasLink)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.download),
                      label: Text(l10n.updateNow),
                      onPressed: () => openDownload(info.downloadUrl),
                    ),
                  )
                else
                  Text(l10n.updateAskHr, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _checking ? null : _checkAgain,
                  child: _checking
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(l10n.updateCheckAgain),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small dismissible card when a newer (but optional) version exists.
class UpdateAvailableBanner extends StatelessWidget {
  const UpdateAvailableBanner({super.key, required this.info});

  final AppUpdateInfo info;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(12),
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Icon(Icons.system_update, color: theme.colorScheme.onPrimaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.updateAvailable(info.latestVersion),
                    style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
                  ),
                ),
                TextButton(
                  onPressed: AppUpdateService.dismissBanner,
                  child: Text(l10n.updateLater),
                ),
                if (info.downloadUrl.isNotEmpty)
                  TextButton(
                    onPressed: () => openDownload(info.downloadUrl),
                    child: Text(l10n.updateNow),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> openDownload(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Could not open $url: $e');
  }
}
