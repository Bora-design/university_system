import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/dashboard_model.dart';
import 'package:ums_app/viewmodels/dashboard_viewmodel.dart';

const _borderColor = Color(0xFFE3ECE6);
const _axisStyle = TextStyle(fontSize: 12, color: AppColors.textGrey);

// 12 -> "12", 76.5 -> "76.5", null -> "-"
String _fmt(double? v) {
  if (v == null) return '-';
  return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DashboardViewModel()..load(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DashboardViewModel>();
    final data = vm.data;

    // Nothing loaded yet: show a spinner or an error with a Retry button
    if (data == null) {
      if (vm.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return _ErrorView(
        message: vm.errorMessage ?? 'Could not load the dashboard',
        onRetry: () => vm.load(),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = constraints.maxWidth < 600 ? 16.0 : 24.0;
        final width = constraints.maxWidth - pad * 2;

        return RefreshIndicator(
          onRefresh: () => vm.load(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(pad),
            children: [
              _Header(isLoading: vm.isLoading, onRefresh: () => vm.load()),
              if (vm.errorMessage != null) ...[
                const SizedBox(height: 12),
                _ErrorBanner(message: vm.errorMessage!),
              ],
              const SizedBox(height: 20),
              _StatCards(totals: data.totals, width: width),
              const SizedBox(height: 20),
              _Charts(data: data, width: width),
              const SizedBox(height: 20),
              _Panel(
                title: 'Courses',
                subtitle: 'Students, attendance and average grade per course',
                child: _CoursesTable(courses: data.courses),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------- Header ----------

class _Header extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onRefresh;

  const _Header({required this.isLoading, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Admin Dashboard',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Overview of the whole university',
                style: TextStyle(fontSize: 13, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
        if (isLoading)
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          )
        else
          IconButton(
            tooltip: 'Refresh',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
          ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE8E8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 56, color: AppColors.textGrey),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: AppColors.textDark),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Stat cards ----------

class _StatCards extends StatelessWidget {
  final DashboardTotals totals;
  final double width;

  const _StatCards({required this.totals, required this.width});

  @override
  Widget build(BuildContext context) {
    final cols = width >= 900 ? 4 : 2;
    const gap = 16.0;
    final cardWidth = ((width - gap * (cols - 1)) / cols).floorToDouble();

    final cards = <Widget>[
      _StatCard(
        label: 'Students',
        value: totals.students,
        icon: Icons.school_rounded,
        tint: const Color(0xFFDAF1DE),
        iconColor: AppColors.primary,
      ),
      _StatCard(
        label: 'Lecturers',
        value: totals.lecturers,
        icon: Icons.person_rounded,
        tint: const Color(0xFFD7EEEA),
        iconColor: const Color(0xFF1F6F6B),
      ),
      _StatCard(
        label: 'Courses',
        value: totals.courses,
        icon: Icons.menu_book_rounded,
        tint: const Color(0xFFE9F3D9),
        iconColor: const Color(0xFF5B8A3C),
      ),
      _StatCard(
        label: 'Departments',
        value: totals.departments,
        icon: Icons.apartment_rounded,
        tint: const Color(0xFFDCEBE3),
        iconColor: AppColors.deep,
      ),
    ];

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final card in cards) SizedBox(width: cardWidth, child: card),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color tint;
  final Color iconColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textGrey,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, size: 38, color: iconColor),
        ],
      ),
    );
  }
}

// ---------- Panel (white card with a title) ----------

class _Panel extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  const _Panel({
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _EmptyText extends StatelessWidget {
  final String text;

  const _EmptyText(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(color: AppColors.textGrey),
        ),
      ),
    );
  }
}

// ---------- Charts ----------

class _Charts extends StatelessWidget {
  final DashboardModel data;
  final double width;

  const _Charts({required this.data, required this.width});

  @override
  Widget build(BuildContext context) {
    final barPanel = _Panel(
      title: 'Students and Lecturers',
      subtitle: 'Per department',
      trailing: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LegendDot(color: AppColors.primary, label: 'Students'),
          SizedBox(width: 12),
          _LegendDot(color: AppColors.accent, label: 'Lecturers'),
        ],
      ),
      child: _DepartmentChart(departments: data.departments),
    );

    final donutPanel = _Panel(
      title: 'Attendance',
      subtitle: 'Average across all courses',
      child: _AttendanceDonut(
        attendance: data.averageAttendance,
        averageGrade: data.averageGrade,
        lowAttendance: data.lowAttendanceStudents,
      ),
    );

    if (width >= 800) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: barPanel),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: donutPanel),
        ],
      );
    }

    return Column(
      children: [
        barPanel,
        const SizedBox(height: 16),
        donutPanel,
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: _axisStyle),
      ],
    );
  }
}

class _DepartmentChart extends StatelessWidget {
  final List<DashboardDepartment> departments;

  const _DepartmentChart({required this.departments});

  String _short(String name) =>
      name.length <= 10 ? name : '${name.substring(0, 9)}..';

  @override
  Widget build(BuildContext context) {
    if (departments.isEmpty) {
      return const _EmptyText('No departments yet');
    }

    int maxVal = 0;
    for (final d in departments) {
      if (d.students > maxVal) maxVal = d.students;
      if (d.lecturers > maxVal) maxVal = d.lecturers;
    }
    final interval = ((maxVal < 4 ? 4 : maxVal) / 4).ceil().toDouble();
    final maxY = interval * 4;

    return SizedBox(
      height: 260,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (value) =>
                FlLine(color: _borderColor, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: interval,
                getTitlesWidget: (value, meta) =>
                    Text(value.toInt().toString(), style: _axisStyle),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= departments.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_short(departments[i].name), style: _axisStyle),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < departments.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  BarChartRodData(
                    toY: departments[i].students.toDouble(),
                    color: AppColors.primary,
                    width: 14,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  BarChartRodData(
                    toY: departments[i].lecturers.toDouble(),
                    color: AppColors.accent,
                    width: 14,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AttendanceDonut extends StatelessWidget {
  final double? attendance;
  final double? averageGrade;
  final int lowAttendance;

  const _AttendanceDonut({
    required this.attendance,
    required this.averageGrade,
    required this.lowAttendance,
  });

  @override
  Widget build(BuildContext context) {
    final value = attendance;

    final sections = value == null
        ? [
            PieChartSectionData(
              value: 1,
              color: AppColors.primaryLight,
              radius: 22,
              showTitle: false,
            ),
          ]
        : [
            PieChartSectionData(
              value: value.clamp(0, 100).toDouble(),
              color: AppColors.primary,
              radius: 22,
              showTitle: false,
            ),
            PieChartSectionData(
              value: (100 - value).clamp(0, 100).toDouble(),
              color: AppColors.primaryLight,
              radius: 22,
              showTitle: false,
            ),
          ];

    return Column(
      children: [
        SizedBox(
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: value == null ? 0 : 3,
                  centerSpaceRadius: 62,
                  startDegreeOffset: -90,
                  sections: sections,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value == null ? '-' : '${_fmt(value)}%',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const Text('Attendance', style: _axisStyle),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _InfoRow(
          color: AppColors.accent,
          label: 'Average grade',
          value: averageGrade == null ? '-' : '${_fmt(averageGrade)} / 100',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          color: AppColors.error,
          label: 'Low attendance students',
          value: '$lowAttendance',
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _InfoRow({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppColors.textGrey),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

// ---------- Courses table ----------

class _CoursesTable extends StatelessWidget {
  final List<DashboardCourse> courses;

  const _CoursesTable({required this.courses});

  Widget _attendanceChip(double? percentage) {
    if (percentage == null) return const Text('-');
    final low = percentage < 75;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: low ? const Color(0xFFFDE8E8) : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${_fmt(percentage)}%',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: low ? AppColors.error : AppColors.primary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (courses.isEmpty) {
      return const _EmptyText('No courses yet');
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.background),
              headingTextStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
              dataRowMinHeight: 52,
              dataRowMaxHeight: 52,
              columnSpacing: 28,
              columns: const [
                DataColumn(label: Text('Code')),
                DataColumn(label: Text('Course')),
                DataColumn(label: Text('Lecturer')),
                DataColumn(label: Text('Students'), numeric: true),
                DataColumn(label: Text('Attendance')),
                DataColumn(label: Text('Avg grade'), numeric: true),
              ],
              rows: [
                for (final c in courses)
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          c.code,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(Text(c.name)),
                      DataCell(Text(c.lecturerName ?? '-')),
                      DataCell(Text('${c.studentCount}')),
                      DataCell(_attendanceChip(c.attendancePercentage)),
                      DataCell(Text(_fmt(c.averageGrade))),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}