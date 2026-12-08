import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/head_models.dart';
import 'package:ums_app/viewmodels/head_viewmodels.dart';
import 'package:ums_app/views/head/widgets/head_widgets.dart';

class HeadCoursesPage extends StatelessWidget {
  final int departmentId;

  const HeadCoursesPage({super.key, required this.departmentId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HeadCoursesViewModel(departmentId)..load(),
      child: const _CoursesView(),
    );
  }
}

class _CoursesView extends StatelessWidget {
  const _CoursesView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HeadCoursesViewModel>();
    final items = vm.items;

    return HeadListLayout(
      searchHint: 'Search by code, course or lecturer',
      onSearch: vm.setQuery,
      onRefresh: vm.load,
      countLabel: '${items.length} courses',
      isLoading: vm.isLoading,
      error: vm.error,
      itemCount: items.length,
      emptyText: 'No courses found in your department',
      emptyIcon: Icons.menu_book_outlined,
      tableHeader: const _Header(),
      rowBuilder: (context, i) => _Row(course: items[i]),
      cardBuilder: (context, i) => _Card(course: items[i]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontWeight: FontWeight.w700,
      color: AppColors.textDark,
    );
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: const Row(
        children: [
          SizedBox(width: 110, child: Text('Code', style: style)),
          Expanded(flex: 3, child: Text('Course name', style: style)),
          Expanded(flex: 2, child: Text('Lecturer', style: style)),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final HeadCourse course;

  const _Row({required this.course});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              course.code,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              course.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              course.lecturerName ?? 'Not assigned',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final HeadCourse course;

  const _Card({required this.course});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: headBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            course.code,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            course.name,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Lecturer: ${course.lecturerName ?? 'Not assigned'}',
            style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}