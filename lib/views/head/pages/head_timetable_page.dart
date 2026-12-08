import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/head_models.dart';
import 'package:ums_app/viewmodels/head_viewmodels.dart';
import 'package:ums_app/views/head/widgets/head_widgets.dart';

const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

class HeadTimetablePage extends StatelessWidget {
  final int departmentId;

  const HeadTimetablePage({super.key, required this.departmentId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HeadTimetableViewModel(departmentId)..load(),
      child: const _TimetableView(),
    );
  }
}

class _TimetableView extends StatelessWidget {
  const _TimetableView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HeadTimetableViewModel>();
    final items = vm.items;

    Widget chip(String label, String? day) {
      final selected = vm.day == day;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => vm.setDay(day),
          selectedColor: AppColors.primaryLight,
          labelStyle: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textGrey,
          ),
        ),
      );
    }

    return HeadListLayout(
      searchHint: 'Search by course, lecturer or room',
      onSearch: vm.setQuery,
      onRefresh: vm.load,
      countLabel: '${items.length} classes',
      isLoading: vm.isLoading,
      error: vm.error,
      itemCount: items.length,
      emptyText: 'No classes found',
      emptyIcon: Icons.calendar_month_outlined,
      extra: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip('All', null),
            for (final day in _days) chip(day.substring(0, 3), day),
          ],
        ),
      ),
      tableHeader: const _Header(),
      rowBuilder: (context, i) => _Row(item: items[i]),
      cardBuilder: (context, i) => _Card(item: items[i]),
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
          SizedBox(width: 120, child: Text('Day', style: style)),
          SizedBox(width: 140, child: Text('Time', style: style)),
          Expanded(flex: 3, child: Text('Course', style: style)),
          Expanded(flex: 2, child: Text('Lecturer', style: style)),
          SizedBox(width: 90, child: Text('Room', style: style)),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final String day;

  const _DayChip(this.day);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        day,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final HeadClassEntry item;

  const _Row({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _DayChip(item.day),
            ),
          ),
          SizedBox(
            width: 140,
            child: Text(
              '${item.startTime} - ${item.endTime}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              '${item.courseCode}  ${item.courseName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              item.lecturerName ?? '-',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: 90, child: Text(item.room ?? '-')),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final HeadClassEntry item;

  const _Card({required this.item});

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
          Row(
            children: [
              _DayChip(item.day),
              const SizedBox(width: 10),
              Text(
                '${item.startTime} - ${item.endTime}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${item.courseCode}  ${item.courseName}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.lecturerName ?? 'No lecturer'}  |  Room ${item.room ?? '-'}',
            style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}