import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/viewmodels/auth_viewmodel.dart';
import 'package:ums_app/views/head/pages/head_courses_page.dart';
import 'package:ums_app/views/head/pages/head_dashboard_page.dart';
import 'package:ums_app/views/head/pages/head_lecturers_page.dart';
import 'package:ums_app/views/head/pages/head_profile_page.dart';
import 'package:ums_app/views/head/pages/head_students_page.dart';
import 'package:ums_app/views/head/pages/head_timetable_page.dart';
import 'package:ums_app/views/head/widgets/head_widgets.dart';
import 'package:ums_app/views/login/login_screen.dart';

class _NavItem {
  final String title;
  final IconData icon;

  const _NavItem(this.title, this.icon);
}

class HeadHomeScreen extends StatefulWidget {
  const HeadHomeScreen({super.key});

  @override
  State<HeadHomeScreen> createState() => _HeadHomeScreenState();
}

class _HeadHomeScreenState extends State<HeadHomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;

  static const List<_NavItem> _items = [
    _NavItem('Dashboard', Icons.dashboard_outlined),
    _NavItem('Courses', Icons.menu_book_outlined),
    _NavItem('Lecturers', Icons.person_outline),
    _NavItem('Students', Icons.school_outlined),
    _NavItem('Timetable', Icons.calendar_month_outlined),
    _NavItem('Profile', Icons.account_circle_outlined),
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

  Widget _page(int departmentId) {
    switch (_index) {
      case 0:
        return HeadDashboardPage(departmentId: departmentId);
      case 1:
        return HeadCoursesPage(departmentId: departmentId);
      case 2:
        return HeadLecturersPage(departmentId: departmentId);
      case 3:
        return HeadStudentsPage(departmentId: departmentId);
      case 4:
        return HeadTimetablePage(departmentId: departmentId);
      default:
        return HeadProfilePage(departmentId: departmentId);
    }
  }

  Widget _sidebar({required bool inDrawer}) {
    return Container(
      width: inDrawer ? null : 260,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: headBorderColor)),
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
                          'Head panel',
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
            const Divider(height: 1, color: headBorderColor),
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

  Widget _topBar({required bool isWide, required String name}) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: headBorderColor)),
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
              if (value == 'profile') _select(5, closeDrawer: false);
              if (value == 'logout') _logout();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'profile', child: Text('Profile')),
              PopupMenuItem(value: 'logout', child: Text('Logout')),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HeadAvatar(name),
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
                        'Department Head',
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
    final user = context.watch<AuthViewModel>().user;
    final departmentId = user?.departmentId;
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
                _topBar(isWide: isWide, name: user?.name ?? 'Head'),
                Expanded(
                  child: departmentId == null
                      ? const HeadCenteredMessage(
                          icon: Icons.apartment_outlined,
                          text:
                              'Your account is not assigned to a department yet.\nPlease ask the Admin to assign one.',
                        )
                      : _page(departmentId),
                ),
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