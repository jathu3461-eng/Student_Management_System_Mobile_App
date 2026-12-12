import 'package:flutter/material.dart';
import '../../core/date_utils.dart';
import '../../models/timetable_entry.dart';
import '../../state/app_controller.dart';
import '../widgets/offline_banner.dart';
import '../widgets/state_views.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onNavigateToTab,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = controller.currentUser;
    final coursesState = controller.coursesState;
    final todayState = controller.todayTimetableState;
    final isOffline = coursesState.isOfflineCached || todayState.isOfflineCached;
    final lastUpdated = todayState.lastUpdated ?? coursesState.lastUpdated;
    final warning = todayState.refreshWarning ?? coursesState.refreshWarning;

    final courseCount = coursesState.data?.length;

    return RefreshIndicator(
      onRefresh: () => controller.loadAllDashboardData(isRefresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (isOffline) ...[
            OfflineBanner(
              lastUpdated: lastUpdated,
              warningMessage: warning,
            ),
            const SizedBox(height: 14),
          ],
          // Welcome & Student Identity Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back,',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.fullName ?? 'Student',
                    key: const Key('home_student_name'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (user != null && user.studentCode.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'ID: ${user.studentCode} • ${user.email}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Summary Row (Course Count + Today's Sessions Count)
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 340;
              final cards = [
                _SummaryMetricCard(
                  key: const Key('home_course_count_card'),
                  icon: Icons.menu_book_rounded,
                  label: 'Enrolled Courses',
                  value: coursesState.isLoading
                      ? '...'
                      : (courseCount?.toString() ?? '—'),
                  onTap: () => onNavigateToTab(1),
                ),
                _SummaryMetricCard(
                  icon: Icons.today_rounded,
                  label: "Today's Classes",
                  value: todayState.isLoading
                      ? '...'
                      : (todayState.data?.length.toString() ?? '—'),
                  onTap: () => onNavigateToTab(2),
                ),
              ];

              if (isNarrow) {
                return Column(
                  children: [
                    cards[0],
                    const SizedBox(height: 10),
                    cards[1],
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[1]),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Timetable",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      AppDateUtils.toFriendlyDate(AppDateUtils.today()),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => onNavigateToTab(2),
                child: const Text('Full Schedule'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildTodayList(context, todayState),
        ],
      ),
    );
  }

  Widget _buildTodayList(
    BuildContext context,
    ResourceState<List<TimetableEntry>> state,
  ) {
    if (state.isLoading && state.data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null && state.data == null) {
      return Card(
        child: ErrorRetryView(
          title: "Couldn't load today's timetable",
          message: state.errorMessage!,
          onRetry: () => controller.loadTodayTimetable(),
        ),
      );
    }

    final entries = state.data ?? const <TimetableEntry>[];
    if (entries.isEmpty) {
      return const Card(
        child: EmptyStateView(
          icon: Icons.event_available_rounded,
          title: 'No classes scheduled today',
          subtitle: 'Check the Timetable tab to browse other dates.',
        ),
      );
    }

    return Column(
      children: entries
          .map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _HomeTimetableCard(entry: entry),
            ),
          )
          .toList(),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: 10),
              Text(
                value,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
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

class _HomeTimetableCard extends StatelessWidget {
  const _HomeTimetableCard({required this.entry});

  final TimetableEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    entry.startTime,
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    entry.endTime,
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.courseCode} • ${entry.courseTitle}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          entry.location,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
