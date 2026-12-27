import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';

/// Displays a generated dynamic invite QR code & copyable deep link.
class InviteQrSheet extends StatelessWidget {
  const InviteQrSheet({
    super.key,
    required this.workspaceName,
    required this.invite,
  });

  final String workspaceName;
  final WorkspaceInviteEntity invite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final deepLink = invite.inviteDeepLink;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              l10n.workspaceInviteQrTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$workspaceName • ${invite.role.firestoreValue.toUpperCase()}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.workspaceInviteScanHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: QrImageView(
                key: const Key('invite_qr_image'),
                data: deepLink,
                version: QrVersions.auto,
                size: 200,
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                dense: true,
                title: Text(l10n.workspaceInviteTokenLabel),
                subtitle: SelectableText(
                  invite.token,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
                trailing: IconButton(
                  tooltip: l10n.commonCopy,
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: deepLink));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.commonCopied)),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: deepLink));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.commonCopied)),
                  );
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.link),
                label: Text('${l10n.commonCopy} ${l10n.workspaceInviteLinkLabel}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
