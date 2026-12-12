import 'package:flutter/material.dart';
import '../../core/date_utils.dart';

/// Displays an honest, high-contrast indicator whenever the UI is presenting
/// cached data while offline or after a failed refresh.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.lastUpdated,
    this.warningMessage,
  });

  final DateTime? lastUpdated;
  final String? warningMessage;

  @override
  Widget build(BuildContext context) {
    final updatedLabel = lastUpdated != null
        ? 'Last updated: ${AppDateUtils.toFriendlyTimestamp(lastUpdated!)}'
        : 'Cached snapshot';

    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Offline mode. Showing cached data. $updatedLabel',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF59E0B)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: Color(0xFFB45309),
              size: 20,
              semanticLabel: 'Offline icon',
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Offline • Showing cached data',
                    style: TextStyle(
                      color: Color(0xFF92400E),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    updatedLabel,
                    style: const TextStyle(
                      color: Color(0xFF92400E),
                      fontSize: 12,
                    ),
                  ),
                  if (warningMessage != null && warningMessage!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      warningMessage!,
                      style: const TextStyle(
                        color: Color(0xFFB45309),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
