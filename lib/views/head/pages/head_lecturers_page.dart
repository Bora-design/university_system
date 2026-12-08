import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/head_models.dart';
import 'package:ums_app/viewmodels/head_viewmodels.dart';
import 'package:ums_app/views/head/widgets/head_widgets.dart';

class HeadLecturersPage extends StatelessWidget {
  final int departmentId;

  const HeadLecturersPage({super.key, required this.departmentId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HeadLecturersViewModel(departmentId)..load(),
      child: const _LecturersView(),
    );
  }
}

class _LecturersView extends StatelessWidget {
  const _LecturersView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HeadLecturersViewModel>();
    final items = vm.items;

    return HeadListLayout(
      searchHint: 'Search by name or username',
      onSearch: vm.setQuery,
      onRefresh: vm.load,
      countLabel: '${items.length} lecturers',
      isLoading: vm.isLoading,
      error: vm.error,
      itemCount: items.length,
      emptyText: 'No lecturers found in your department',
      emptyIcon: Icons.person_outline,
      tableHeader: const _Header(),
      rowBuilder: (context, i) => _Row(person: items[i]),
      cardBuilder: (context, i) => _Card(person: items[i]),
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
          Expanded(flex: 3, child: Text('Name', style: style)),
          Expanded(flex: 2, child: Text('Username', style: style)),
          Expanded(flex: 3, child: Text('Department', style: style)),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final HeadPerson person;

  const _Row({required this.person});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                HeadAvatar(person.name),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    person.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(flex: 2, child: Text('@${person.username}')),
          Expanded(
            flex: 3,
            child: Text(
              person.departmentName ?? '-',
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
  final HeadPerson person;

  const _Card({required this.person});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: headBorderColor),
      ),
      child: Row(
        children: [
          HeadAvatar(person.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '@${person.username}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}