import 'package:flutter/material.dart';
import '../../models/attendance_summary.dart';
import '../../state/app_controller.dart';
import '../widgets/offline_banner.dart';
import '../widgets/state_views.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.attendanceState;

    return RefreshIndicator(
      onRefresh: () => controller.loadAttendance(isRefresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (state.isOfflineCached) ...[
            OfflineBanner(
              lastUpdated: state.lastUpdated,
              warningMessage: state.refreshWarning,
            ),
            const SizedBox(height: 14),
          ],
          _buildContent(context, state),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ResourceState<List<AttendanceSummary>> state,
  ) {
    if (state.isLoading && state.data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null && state.data == null) {
      return ErrorRetryView(
        title: 'No saved attendance available',
        message: state.errorMessage!,
        onRetry: () => controller.loadAttendance(),
      );
    }

    final items = state.data ?? const <AttendanceSummary>[];
    if (items.isEmpty) {
      return const EmptyStateView(
        icon: Icons.fact_check_outlined,
        title: 'No attendance records',
        subtitle: 'Attendance summaries for your courses will appear here.',
      );
    }

    return Column(
      children: items
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AttendanceCard(item: item),
            ),
          )
          .toList(),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.item});

  final AttendanceSummary item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = item.percentage;

    Color badgeBg;
    Color badgeFg;
    if (item.hasNoSessions) {
      badgeBg = Colors.grey.shade200;
      badgeFg = Colors.grey.shade800;
    } else if ((pct ?? 0) >= 75) {
      badgeBg = const Color(0xFFDCFCE7);
      badgeFg = const Color(0xFF166534);
    } else {
      badgeBg = const Color(0xFFFEE2E2);
      badgeFg = const Color(0xFF991B1B);
    }

    return Semantics(
      container: true,
      label:
          '${item.courseCode} ${item.courseTitle}, ${item.attendedSessions} of ${item.totalSessions} sessions, ${item.formattedPercentage}',
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.courseCode,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.courseTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.formattedPercentage,
                      style: TextStyle(
                        color: badgeFg,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct == null ? 0.0 : (pct / 100.0).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
                  color: item.hasNoSessions
                      ? Colors.grey.shade400
                      : ((pct ?? 0) >= 75
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFDC2626)),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.hasNoSessions
                    ? '0 / 0 sessions recorded — attendance percentage will appear after the first session.'
                    : '${item.attendedSessions} / ${item.totalSessions} sessions attended',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
