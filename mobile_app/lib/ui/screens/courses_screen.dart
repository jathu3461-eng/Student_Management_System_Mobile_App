import 'package:flutter/material.dart';
import '../../models/course.dart';
import '../../state/app_controller.dart';
import '../widgets/offline_banner.dart';
import '../widgets/state_views.dart';
import 'course_detail_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.controller.courseSearchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.coursesState;
    final filtered = widget.controller.filteredCourses;
    final query = widget.controller.courseSearchQuery;

    return RefreshIndicator(
      onRefresh: () => widget.controller.loadCourses(isRefresh: true),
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
          TextField(
            key: const Key('courses_search_field'),
            controller: _searchController,
            onChanged: widget.controller.setCourseSearchQuery,
            decoration: InputDecoration(
              labelText: 'Search courses',
              hintText: 'Code, title, or instructor',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        widget.controller.setCourseSearchQuery('');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          _buildBody(context, state, filtered, query),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ResourceState<List<Course>> state,
    List<Course> filtered,
    String query,
  ) {
    if (state.isLoading && state.data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null && state.data == null) {
      return ErrorRetryView(
        title: "Couldn't load courses",
        message: state.errorMessage!,
        onRetry: () => widget.controller.loadCourses(),
      );
    }

    if ((state.data ?? const <Course>[]).isEmpty) {
      return const EmptyStateView(
        icon: Icons.menu_book_outlined,
        title: 'No enrolled courses',
        subtitle: 'Your enrolled courses will appear here once assigned.',
      );
    }

    if (filtered.isEmpty) {
      return EmptyStateView(
        icon: Icons.search_off_rounded,
        title: 'No matching courses',
        subtitle: 'No courses match "$query".',
        actionLabel: 'Clear Search',
        onAction: () {
          _searchController.clear();
          widget.controller.setCourseSearchQuery('');
        },
      );
    }

    return Column(
      children: filtered
          .map(
            (course) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CourseCard(
                course: course,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CourseDetailScreen(
                        course: course,
                        attendance: widget.controller
                            .attendanceForCourse(course.courseCode),
                      ),
                    ),
                  );
                },
              ),
            ),
          )
          .toList(),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course, required this.onTap});

  final Course course;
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
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  course.courseCode,
                  style: TextStyle(
                    color: theme.colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      course.instructor,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.outline,
                semanticLabel: 'View course details',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
