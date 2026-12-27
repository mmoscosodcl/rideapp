import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';

/// Deep-link screen `/workspaces/:wsId/join?inviteId=...&token=...`.
class AcceptInviteScreen extends StatefulWidget {
  const AcceptInviteScreen({
    super.key,
    required this.workspaceId,
    required this.inviteId,
    required this.token,
  });

  final String workspaceId;
  final String inviteId;
  final String token;

  @override
  State<AcceptInviteScreen> createState() => _AcceptInviteScreenState();
}

class _AcceptInviteScreenState extends State<AcceptInviteScreen> {
  bool _isSubmitting = false;
  String? _error;

  Future<void> _accept() async {
    final authState = context.read<AuthBloc>().state;
    final uid = authState.session?.uid;
    if (uid == null) return;
    final displayName =
        authState.profile?.displayName ?? authState.session?.displayName ?? 'Rider';

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await context.read<WorkspacesRepository>().acceptInvite(
            workspaceId: widget.workspaceId,
            inviteId: widget.inviteId,
            token: widget.token,
            joiningUid: uid,
            joiningDisplayName: displayName,
          );
      if (mounted) {
        context.go('/workspaces');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.inversePrimary,
        title: Text(l10n.workspaceInviteAcceptTitle),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.group_add,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.workspaceInviteAcceptTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Workspace: ${widget.workspaceId}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _isSubmitting ? null : _accept,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.workspaceInviteAcceptButton),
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
