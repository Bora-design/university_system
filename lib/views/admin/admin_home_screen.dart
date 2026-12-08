import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/viewmodels/auth_viewmodel.dart';
import 'package:ums_app/views/admin/pages/admin_dashboard_page.dart';
import 'package:ums_app/views/admin/pages/admin_students_page.dart';
import 'package:ums_app/views/admin/pages/admin_enrollments_page.dart';
import 'package:ums_app/views/admin/pages/admin_timetable_page.dart';
import 'package:ums_app/views/admin/pages/admin_departments_page.dart';
import 'package:ums_app/views/admin/pages/admin_lecturers_page.dart';
import 'package:ums_app/views/admin/pages/admin_courses_page.dart';
import 'package:ums_app/views/admin/pages/admin_heads_page.dart';
import 'package:ums_app/views/login/login_screen.dart';

const _borderColor = Color(0xFFE3ECE6);

class _NavItem {
  final String title;
  final IconData icon;

  const _NavItem(this.title, this.icon);
}

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;

  static const List<_NavItem> _items = [
    _NavItem('Dashboard', Icons.dashboard_outlined),
    _NavItem('Students', Icons.school_outlined),
    _NavItem('Lecturers', Icons.person_outline),
    _NavItem('Department Heads', Icons.supervisor_account_outlined),
    _NavItem('Departments', Icons.apartment_outlined),
    _NavItem('Courses', Icons.menu_book_outlined),
    _NavItem('Enrollments', Icons.how_to_reg_outlined),
    _NavItem('Timetable', Icons.calendar_month_outlined),
  ];

  void _select(int index, {required bool closeDrawer}) {
    setState(() => _index = index);
    if (closeDrawer) Navigator.of(context).pop();
  }

  void _logout() {
    context.read<AuthViewModel>().logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  // The page shown in the main area. Pages not built yet show "coming soon".
  Widget _page() {
    if (_index == 0) return const AdminDashboardPage();
    if (_index == 2) return const AdminLecturersPage();
    if (_index == 3) return const AdminHeadsPage();
    if (_index == 5) return const AdminCoursesPage();
    if (_index == 4) return const AdminDepartmentsPage();
    if (_index == 6) return const AdminEnrollmentsPage();
    if (_index == 7) return const AdminTimetablePage();
    if (_index == 1) return const AdminStudentsPage();
    final item = _items[_index];
    return _ComingSoon(title: item.title, icon: item.icon);
  }

  Widget _sidebar({required bool inDrawer}) {
    return Container(
      width: inDrawer ? null : 260,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: _borderColor)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    width: 44,
                    height: 44,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.school_rounded,
                      size: 40,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'UMS',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Admin panel',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _items.length,
                itemBuilder: (context, i) => _NavTile(
                  item: _items[i],
                  selected: i == _index,
                  onTap: () => _select(i, closeDrawer: inDrawer),
                ),
              ),
            ),
            const Divider(height: 1, color: _borderColor),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _NavTile(
                item: const _NavItem('Logout', Icons.logout),
                selected: false,
                color: AppColors.error,
                onTap: _logout,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar({required bool isWide}) {
    final user = context.watch<AuthViewModel>().user;
    final name = user?.name ?? 'Admin';
    final initial = name.isEmpty ? 'A' : name[0].toUpperCase();

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _borderColor)),
      ),
      child: Row(
        children: [
          if (!isWide)
            IconButton(
              tooltip: 'Menu',
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          Expanded(
            child: Text(
              _items[_index].title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'logout') _logout();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'logout', child: Text('Logout')),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isWide) ...[
                  const SizedBox(width: 10),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                      const Text(
                        'Admin',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ],
                const Icon(Icons.keyboard_arrow_down,
                    color: AppColors.textGrey),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: isWide ? null : Drawer(child: _sidebar(inDrawer: true)),
      body: Row(
        children: [
          if (isWide) _sidebar(inDrawer: false),
          Expanded(
            child: Column(
              children: [
                _topBar(isWide: isWide),
                Expanded(child: _page()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  const _NavTile({
    required this.item,
    required this.selected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? (selected ? AppColors.primary : AppColors.textGrey);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? AppColors.primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(item.icon, size: 22, color: fg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      color: fg,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  final String title;
  final IconData icon;

  const _ComingSoon({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'This section is coming soon',
            style: TextStyle(color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}



