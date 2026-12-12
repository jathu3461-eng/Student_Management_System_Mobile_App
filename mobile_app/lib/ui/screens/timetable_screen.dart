import 'package:flutter/material.dart';
import '../../core/date_utils.dart';
import '../../models/timetable_entry.dart';
import '../../state/app_controller.dart';
import '../widgets/offline_banner.dart';
import '../widgets/state_views.dart';

class TimetableScreen extends StatelessWidget {
  const TimetableScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _pickDate(BuildContext context) async {
    final current = controller.selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      await controller.selectDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = controller.selectedDate;
    final today = AppDateUtils.today();
    final tomorrow = today.add(const Duration(days: 1));
    final emptyFixtureDay = today.add(const Duration(days: 2));
    final state = controller.timetableState;

    return RefreshIndicator(
      onRefresh: () => controller.loadTimetable(isRefresh: true),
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
          // Date selector bar
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        key: const Key('timetable_prev_day'),
                        tooltip: 'Previous day',
                        onPressed: () => controller.selectDate(
                          selected.subtract(const Duration(days: 1)),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Expanded(
                        child: InkWell(
                          key: const Key('timetable_date_picker_button'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _pickDate(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              children: [
                                Text(
                                  AppDateUtils.toFriendlyDate(selected),
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Tap to choose date',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('timetable_next_day'),
                        tooltip: 'Next day',
                        onPressed: () => controller.selectDate(
                          selected.add(const Duration(days: 1)),
                        ),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      ChoiceChip(
                        key: const Key('timetable_chip_today'),
                        label: const Text('Today'),
                        selected: AppDateUtils.isSameDay(selected, today),
                        onSelected: (_) => controller.selectDate(today),
                      ),
                      ChoiceChip(
                        key: const Key('timetable_chip_tomorrow'),
                        label: const Text('Tomorrow'),
                        selected: AppDateUtils.isSameDay(selected, tomorrow),
                        onSelected: (_) => controller.selectDate(tomorrow),
                      ),
                      ChoiceChip(
                        key: const Key('timetable_chip_empty_day'),
                        label: const Text('+2 Days'),
                        selected:
                            AppDateUtils.isSameDay(selected, emptyFixtureDay),
                        onSelected: (_) =>
                            controller.selectDate(emptyFixtureDay),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildContent(context, state, selected),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ResourceState<List<TimetableEntry>> state,
    DateTime selected,
  ) {
    if (state.isLoading && state.data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null && state.data == null) {
      return ErrorRetryView(
        title: 'No saved timetable available',
        message: state.errorMessage!,
        onRetry: () => controller.loadTimetable(),
      );
    }

    final entries = state.data ?? const <TimetableEntry>[];
    if (entries.isEmpty) {
      return EmptyStateView(
        icon: Icons.event_busy_rounded,
        title: 'No classes scheduled',
        subtitle:
            'There are no sessions for ${AppDateUtils.toFriendlyDate(selected)}.',
        actionLabel: 'Refresh',
        onAction: () => controller.loadTimetable(isRefresh: true),
      );
    }

    return Column(
      children: entries
          .map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TimetableSessionCard(entry: entry),
            ),
          )
          .toList(),
    );
  }
}

class _TimetableSessionCard extends StatelessWidget {
  const _TimetableSessionCard({required this.entry});

  final TimetableEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 72,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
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
                    'to',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    entry.endTime,
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.courseCode,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.courseTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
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
                  if (entry.instructor.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            entry.instructor,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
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
