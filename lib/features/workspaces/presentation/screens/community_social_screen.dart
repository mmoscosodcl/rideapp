import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/workspaces/presentation/cubit/social_cubit.dart';

/// Asymmetrical Social Graph directory allowing riders to follow/unfollow peers.
class CommunitySocialScreen extends StatelessWidget {
  const CommunitySocialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.inversePrimary,
        title: Text(l10n.socialCommunityTitle),
      ),
      body: BlocBuilder<SocialCubit, SocialState>(
        builder: (context, state) {
          final riders = state.discoverableRiders;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Column(
                            children: [
                              Text(
                                '${state.followingIds.length}',
                                key: const Key('social_following_count'),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(l10n.profileFollowing),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Column(
                            children: [
                              Text(
                                '${state.followerIds.length}',
                                key: const Key('social_followers_count'),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(l10n.profileFollowers),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.isLoading && riders.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : riders.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                l10n.socialNoRidersYet,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: riders.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final rider = riders[index];
                              final following = state.isFollowing(rider.uid);
                              final initial = rider.displayName.isNotEmpty
                                  ? rider.displayName[0].toUpperCase()
                                  : 'R';

                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        theme.colorScheme.primaryContainer,
                                    child: Text(
                                      initial,
                                      style: TextStyle(
                                        color: theme
                                            .colorScheme.onPrimaryContainer,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text(rider.displayName),
                                  subtitle: rider.bio != null
                                      ? Text(rider.bio!)
                                      : null,
                                  trailing: following
                                      ? OutlinedButton(
                                          key: Key(
                                            'social_follow_btn_${rider.uid}',
                                          ),
                                          onPressed: () => context
                                              .read<SocialCubit>()
                                              .toggleFollow(rider.uid),
                                          child: Text(
                                            l10n.socialFollowingButton,
                                          ),
                                        )
                                      : FilledButton(
                                          key: Key(
                                            'social_follow_btn_${rider.uid}',
                                          ),
                                          onPressed: () => context
                                              .read<SocialCubit>()
                                              .toggleFollow(rider.uid),
                                          child: Text(l10n.socialFollow),
                                        ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}
