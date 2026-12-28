import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/media_gps/presentation/widgets/watermarked_photo_frame.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';
import 'package:rideapp/features/scores/domain/services/score_markdown_exporter.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_bloc.dart';
import 'package:rideapp/features/scores/presentation/widgets/branded_score_card_widget.dart';
import 'package:share_plus/share_plus.dart';

/// Public micro-landing screen mapped to `/s/:scoreId` (Blueprint Section 2.D).
class PublicScoreShareScreen extends StatefulWidget {
  const PublicScoreShareScreen({
    super.key,
    required this.scoreId,
  });

  final String scoreId;

  @override
  State<PublicScoreShareScreen> createState() => _PublicScoreShareScreenState();
}

class _PublicScoreShareScreenState extends State<PublicScoreShareScreen> {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  ScoreEntity? _score;
  bool _isLoading = true;
  bool _isSharingPng = false;

  @override
  void initState() {
    super.initState();
    _loadScore();
  }

  Future<void> _loadScore() async {
    final scoresBloc = context.read<ScoresBloc>();
    final cached = scoresBloc.state.findById(widget.scoreId);
    if (cached != null) {
      setState(() {
        _score = cached;
        _isLoading = false;
      });
      return;
    }

    try {
      final fetched = await context.read<ScoresRepository>().getPublicScoreById(
            widget.scoreId,
            fallbackWorkspaceId: scoresBloc.state.workspaceId,
          );
      if (mounted) {
        setState(() {
          _score = fetched;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _copyLink(ScoreEntity score) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: score.publicShareUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.commonCopied)),
    );
  }

  Future<void> _copyMarkdown(ScoreEntity score) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(
      ClipboardData(text: ScoreMarkdownExporter.export(score)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.scoresMarkdownCopied)),
    );
  }

  Future<void> _sharePng(ScoreEntity score) async {
    setState(() => _isSharingPng = true);
    try {
      final bytes = await captureWatermarkedPngBytes(_cardBoundaryKey);
      final tempDir = await getTemporaryDirectory();
      final outFile = File(
        '${tempDir.path}${Platform.pathSeparator}rideapp_public_${score.id}.png',
      );
      await outFile.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(outFile.path, mimeType: 'image/png')],
        text: ScoreMarkdownExporter.export(score),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Share error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSharingPng = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scoresPublicLandingTitle),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _score == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.scoresNotFoundMessage,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    BrandedScoreCardWidget(
                      score: _score!,
                      boundaryKey: _cardBoundaryKey,
                    ),
                    const SizedBox(height: 16),
                    Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: const Icon(Icons.link_rounded),
                        title: Text(
                          _score!.publicShareUrl,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: l10n.commonCopy,
                          icon: const Icon(Icons.copy_rounded),
                          onPressed: () => _copyLink(_score!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed:
                                _isSharingPng ? null : () => _sharePng(_score!),
                            icon: const Icon(Icons.ios_share_rounded),
                            label: Text(l10n.scoresSharePngAction),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => _copyMarkdown(_score!),
                            icon: const Icon(Icons.code_rounded),
                            label: Text(l10n.scoresCopyMarkdownAction),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}
