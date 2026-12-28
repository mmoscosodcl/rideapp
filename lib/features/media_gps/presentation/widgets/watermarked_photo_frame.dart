import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:rideapp/core/constants/app_constants.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';

/// Rasterizes the [RepaintBoundary] attached to [boundaryKey] into PNG bytes
/// for the Dual Media Pipeline watermarked derivative.
Future<Uint8List> captureWatermarkedPngBytes(
  GlobalKey boundaryKey, {
  double pixelRatio = 2.0,
}) async {
  final renderObject = boundaryKey.currentContext?.findRenderObject();
  if (renderObject is! RenderRepaintBoundary) {
    throw StateError('Watermark RepaintBoundary is not attached to the tree.');
  }
  final image = await renderObject.toImage(pixelRatio: pixelRatio);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (byteData == null) {
    throw StateError('Failed to encode watermarked image as PNG.');
  }
  return byteData.buffer.asUint8List();
}

/// Renders a captured photo with the Blueprint Section 2.E bottom-right overlay
/// stamping redacted GPS coordinates, human-readable location, UTC timestamp,
/// privacy tier badge, and `rideapp` branding.
class WatermarkedPhotoFrame extends StatelessWidget {
  const WatermarkedPhotoFrame({
    super.key,
    required this.boundaryKey,
    required this.imageBytes,
    required this.metadata,
  });

  final GlobalKey boundaryKey;
  final Uint8List imageBytes;
  final SpatialMetadata metadata;

  @override
  Widget build(BuildContext context) {
    final privacyBadge = switch (metadata.privacy) {
      GpsPrivacy.exact => 'EXACT GPS',
      GpsPrivacy.cityOnly => 'CITY ONLY',
      GpsPrivacy.stripped => 'NO GPS DATA',
    };

    final privacyColor = switch (metadata.privacy) {
      GpsPrivacy.exact => const Color(0xFF4CAF50),
      GpsPrivacy.cityOnly => const Color(0xFFFFB300),
      GpsPrivacy.stripped => const Color(0xFF90A4AE),
    };

    final coords = metadata.formattedCoordinates;
    final address = metadata.addressText;

    return RepaintBoundary(
      key: boundaryKey,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(
                imageBytes,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: Colors.blueGrey.shade900,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.landscape_outlined,
                    size: 56,
                    color: Colors.white54,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 120,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                left: 12,
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 300),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: privacyColor.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: privacyColor,
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                privacyBadge,
                                style: TextStyle(
                                  color: privacyColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.route_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            const Text(
                              AppConstants.appName,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (address != null)
                          Text(
                            address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (coords != null)
                          Text(
                            metadata.geohash != null
                                ? '$coords • #${metadata.geohash}'
                                : coords,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 10,
                              fontFamily: 'monospace',
                            ),
                          )
                        else
                          Text(
                            'Location data stripped',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 10,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        Text(
                          metadata.formattedUtcTimestamp,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
