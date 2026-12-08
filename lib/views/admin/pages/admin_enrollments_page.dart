import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/enrollment_model.dart';
import 'package:ums_app/viewmodels/enrollment_viewmodel.dart';

const _borderColor = Color(0xFFE3ECE6);

const _cardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: _borderColor)),
);

void _showSnack(BuildContext context, String? text, {required bool isError}) {
  if (text == null || text.isEmpty) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: isError ? AppColors.error : AppColors.success,
    ),
  );
}

Future<void> _openAddDialog(BuildContext context) {
  final vm = context.read<EnrollmentViewModel>();
  vm.loadStudents();
  // The dialog lives outside this page's tree, so we pass the same view model in
  return showDialog(
    context: context,
    builder: (_) => ChangeNotifierProvider.value(
      value: vm,
      child: const _AddStudentDialog(),
    ),
  );
}

Future<void> _confirmRemove(BuildContext context, EnrollmentModel e) async {
  final vm = context.read<EnrollmentViewModel>();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Remove student'),
      content: Text(
        'Remove ${e.studentName} from ${e.courseCode}?\n\n'
        'Their attendance and grade records are kept.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          child: const Text('Remove'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;

  final ok = await vm.remove(e);
  if (!context.mounted) return;
  _showSnack(context, vm.message, isError: !ok);
}

class AdminEnrollmentsPage extends StatelessWidget {
  const AdminEnrollmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => EnrollmentViewModel()..loadCourses(),
      child: const _EnrollmentsView(),
    );
  }
}

class _EnrollmentsView extends StatelessWidget {
  const _EnrollmentsView();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        if (isWide) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 340,
                  child: _CoursesPanel(
                    onSelect: (course) =>
                        context.read<EnrollmentViewModel>().selectCourse(course),
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(child: _DetailPanel()),
              ],
            ),
          );
        }

        // Narrow screen: pick a course, then open its student page
        return Padding(
          padding: const EdgeInsets.all(16),
          child: _CoursesPanel(
            onSelect: (course) {
              final vm = context.read<EnrollmentViewModel>();
              vm.selectCourse(course);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const _CourseDetailPage(),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ---------- Left side: course list ----------

class _CoursesPanel extends StatelessWidget {
  final ValueChanged<EnrollmentCourse> onSelect;

  const _CoursesPanel({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EnrollmentViewModel>();

    final Widget body;
    if (vm.isLoadingCourses && vm.courses.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (vm.coursesError != null && vm.courses.isEmpty) {
      body = _CenteredMessage(
        icon: Icons.cloud_off_rounded,
        text: vm.coursesError!,
        onRetry: vm.loadCourses,
      );
    } else if (vm.courses.isEmpty) {
      body = const _CenteredMessage(
        icon: Icons.menu_book_outlined,
        text: 'No courses found',
      );
    } else {
      body = ListView.separated(
        itemCount: vm.courses.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, i) {
          final course = vm.courses[i];
          return _CourseTile(
            course: course,
            selected: vm.selectedCourse?.id == course.id,
            onTap: () => onSelect(course),
          );
        },
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Courses',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: vm.setSearch,
            decoration: const InputDecoration(
              hintText: 'Search courses',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  final EnrollmentCourse course;
  final bool selected;
  final VoidCallback onTap;

  const _CourseTile({
    required this.course,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryLight : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.code,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color:
                            selected ? AppColors.primary : AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      course.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textDark),
                    ),
                    if (course.departmentName != null)
                      Text(
                        course.departmentName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textGrey,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textGrey),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Right side: students of the selected course ----------

class _DetailPanel extends StatelessWidget {
  const _DetailPanel();

  @override
  Widget build(BuildContext context) {
    final course = context.watch<EnrollmentViewModel>().selectedCourse;

    return Container(
      decoration: _cardDecoration,
      child: course == null
          ? const _CenteredMessage(
              icon: Icons.touch_app_outlined,
              text: 'Select a course to manage its students',
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: _CourseHeader(course: course, compact: false),
                ),
                const Divider(height: 1, color: _borderColor),
                const Expanded(child: _EnrolledList()),
              ],
            ),
    );
  }
}

class _CourseHeader extends StatelessWidget {
  final EnrollmentCourse course;
  final bool compact;

  const _CourseHeader({required this.course, required this.compact});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EnrollmentViewModel>();

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${course.code}  ${course.name}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Lecturer: ${course.lecturerName ?? 'Not assigned'}',
          style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
        ),
      ],
    );

    final countChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${vm.enrollments.length} students',
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );

    if (compact) {
      return Row(
        children: [
          Expanded(child: info),
          const SizedBox(width: 12),
          countChip,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: info),
        const SizedBox(width: 12),
        countChip,
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: vm.isBusy ? null : () => _openAddDialog(context),
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Add student'),
        ),
      ],
    );
  }
}

class _EnrolledList extends StatelessWidget {
  const _EnrolledList();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EnrollmentViewModel>();

    if (vm.isLoadingEnrollments) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.enrollmentsError != null) {
      return _CenteredMessage(
        icon: Icons.cloud_off_rounded,
        text: vm.enrollmentsError!,
        onRetry: vm.loadEnrollments,
      );
    }
    if (vm.enrollments.isEmpty) {
      return const _CenteredMessage(
        icon: Icons.group_outlined,
        text: 'No students are enrolled in this course yet',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: vm.enrollments.length,
      separatorBuilder: (_, _) => const Divider(height: 1, color: _borderColor),
      itemBuilder: (context, i) {
        final e = vm.enrollments[i];
        final initial =
            e.studentName.isEmpty ? '?' : e.studentName[0].toUpperCase();
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.primaryLight,
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          title: Text(
            e.studentName,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text('@${e.studentUsername}'),
          trailing: IconButton(
            tooltip: 'Remove from course',
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            onPressed: vm.isBusy ? null : () => _confirmRemove(context, e),
          ),
        );
      },
    );
  }
}

// ---------- Narrow screens: one page per course ----------

class _CourseDetailPage extends StatelessWidget {
  const _CourseDetailPage();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EnrollmentViewModel>();
    final course = vm.selectedCourse;

    if (course == null) {
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      appBar: AppBar(title: Text(course.code)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: vm.isBusy ? null : () => _openAddDialog(context),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add student'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: _CourseHeader(course: course, compact: true),
          ),
          const Divider(height: 1, color: _borderColor),
          const Expanded(child: _EnrolledList()),
        ],
      ),
    );
  }
}

// ---------- Add student pop-up ----------

class _AddStudentDialog extends StatefulWidget {
  const _AddStudentDialog();

  @override
  State<_AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<_AddStudentDialog> {
  String _query = '';
  String? _status;
  bool _statusIsError = false;
  int? _addingId;

  Future<void> _add(EnrollmentStudent student) async {
    final vm = context.read<EnrollmentViewModel>();
    setState(() {
      _addingId = student.id;
      _status = null;
    });

    final ok = await vm.enroll(student.id);
    if (!mounted) return;

    setState(() {
      _addingId = null;
      _status = vm.message;
      _statusIsError = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EnrollmentViewModel>();
    final q = _query.toLowerCase();
    final status = _status;

    final students = vm.availableStudents
        .where(
          (s) =>
              q.isEmpty ||
              s.name.toLowerCase().contains(q) ||
              s.username.toLowerCase().contains(q),
        )
        .toList();

    final Widget list;
    if (vm.isLoadingStudents) {
      list = const Center(child: CircularProgressIndicator());
    } else if (vm.studentsError != null) {
      list = _CenteredMessage(
        icon: Icons.cloud_off_rounded,
        text: vm.studentsError!,
        onRetry: vm.loadStudents,
      );
    } else if (students.isEmpty) {
      list = _CenteredMessage(
        icon: Icons.people_outline,
        text: _query.isEmpty
            ? 'All students are already enrolled'
            : 'No students match your search',
      );
    } else {
      list = ListView.separated(
        itemCount: students.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: _borderColor),
        itemBuilder: (context, i) {
          final s = students[i];
          final initial = s.name.isEmpty ? '?' : s.name[0].toUpperCase();
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              child: Text(
                initial,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            title: Text(
              s.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '@${s.username}  ${s.departmentName ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: _addingId == s.id
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : TextButton(
                    onPressed: vm.isBusy ? null : () => _add(s),
                    child: const Text('Add'),
                  ),
          );
        },
      );
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: SizedBox(
        width: 480,
        height: 540,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Add student to ${vm.selectedCourse?.code ?? ''}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search students',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              if (status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color:
                          _statusIsError ? AppColors.error : AppColors.success,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(child: list),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Small shared widget ----------

class _CenteredMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  const _CenteredMessage({
    required this.icon,
    required this.text,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.textGrey),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textGrey),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}