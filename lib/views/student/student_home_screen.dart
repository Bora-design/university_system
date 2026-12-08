import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/core/app_theme.dart';
import 'package:ums_app/models/course_model.dart';
import 'package:ums_app/models/student_model.dart';
import 'package:ums_app/models/timetable_model.dart';
import 'package:ums_app/models/user_model.dart';
import 'package:ums_app/services/student_service.dart';
import 'package:ums_app/viewmodels/auth_viewmodel.dart';
import 'package:ums_app/views/login/login_screen.dart';
import 'package:ums_app/views/student/attendance_qr_scanner_screen.dart';

class _NavItem {
  final String title;
  final IconData icon;

  const _NavItem(this.title, this.icon);
}

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late Future<StudentDashboardData> _dashboardFuture;
  int _index = 0;

  static const _items = [
    _NavItem('Dashboard', Icons.dashboard_outlined),
    _NavItem('My Profile', Icons.account_circle_outlined),
    _NavItem('Course Registration', Icons.how_to_reg_outlined),
    _NavItem('My Timetable', Icons.calendar_month_outlined),
    _NavItem('My Attendance', Icons.fact_check_outlined),
    _NavItem('My Grades', Icons.school_outlined),
    _NavItem('Tuition Payments', Icons.payments_outlined),
    _NavItem('Notifications', Icons.notifications_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _fetchDashboard();
  }

  Future<StudentDashboardData> _fetchDashboard() {
    final studentId = context.read<AuthViewModel>().user?.id;
    if (studentId == null) {
      return Future.error(StateError('Please sign in again.'));
    }
    return StudentService().fetchDashboard(studentId);
  }

  void _retry() {
    setState(() => _dashboardFuture = _fetchDashboard());
  }

  void _select(int index, {required bool closeDrawer}) {
    setState(() => _index = index);
    if (closeDrawer) Navigator.of(context).pop();
  }

  void _openScanner() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AttendanceQrScannerScreen(),
      ),
    );
  }

  void _logout() {
    context.read<AuthViewModel>().logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Widget _sidebar({required bool inDrawer}) {
    return Container(
      width: inDrawer ? null : 260,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFE3ECE6))),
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
                    errorBuilder: (_, _, _) => const Icon(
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
                          'Student panel',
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
                itemBuilder: (_, i) => _StudentNavTile(
                  item: _items[i],
                  selected: i == _index,
                  onTap: () => _select(i, closeDrawer: inDrawer),
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE3ECE6)),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _StudentNavTile(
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
        border: Border(bottom: BorderSide(color: Color(0xFFE3ECE6))),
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
          IconButton(
            tooltip: 'Scan attendance',
            onPressed: _openScanner,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _retry,
            icon: const Icon(Icons.refresh),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primaryLight,
            child: Text(
              name.isEmpty ? 'S' : name.characters.first.toUpperCase(),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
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
                _topBar(isWide: isWide, name: user?.name ?? 'Student'),
                Expanded(
                  child: FutureBuilder<StudentDashboardData>(
                    future: _dashboardFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: _DashboardError(
                              message: ApiClient.errorMessage(snapshot.error!),
                              onRetry: _retry,
                            ),
                          ),
                        );
                      }

                      final data = snapshot.data!;
                      return _StudentPage(
                        index: _index,
                        data: data,
                        user: user,
                        onRefresh: _retry,
                        onNavigate: (index) =>
                            _select(index, closeDrawer: false),
                        onScan: _openScanner,
                      );
                    },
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

class _StudentNavTile extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  const _StudentNavTile({
    required this.item,
    required this.selected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final foreground =
        color ?? (selected ? AppColors.primary : AppColors.textGrey);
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
                Icon(item.icon, size: 22, color: foreground),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      color: foreground,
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

class _StudentPage extends StatelessWidget {
  final int index;
  final StudentDashboardData data;
  final UserModel? user;
  final VoidCallback onRefresh;
  final ValueChanged<int> onNavigate;
  final VoidCallback onScan;

  const _StudentPage({
    required this.index,
    required this.data,
    required this.user,
    required this.onRefresh,
    required this.onNavigate,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    switch (index) {
      case 1:
        return _StudentProfilePage(user: user);
      case 2:
        return _CourseRegistrationPage(
          studentId: user?.id,
          enrolledCourses: data.courses,
          onRegistered: onRefresh,
        );
      case 3:
        return _TimetablePage(studentId: user?.id);
      case 4:
        return _AttendancePage(attendance: data.attendance, onScan: onScan);
      case 5:
        return _GradesPage(gpa: data.gpa, grades: data.grades);
      case 6:
        return const _NotConfiguredPage(
          title: 'Tuition Payments',
          icon: Icons.payments_outlined,
          message: 'Tuition payment details are not available yet. Please contact the university finance office.',
        );
      case 7:
        return const _NotConfiguredPage(
          title: 'Notifications',
          icon: Icons.notifications_outlined,
          message: 'Notifications are not configured for this account yet.',
        );
      default:
        return _DashboardPage(
          data: data,
          onNavigate: onNavigate,
          onScan: onScan,
        );
    }
  }
}

class _DashboardPage extends StatelessWidget {
  final StudentDashboardData data;
  final ValueChanged<int> onNavigate;
  final VoidCallback onScan;

  const _DashboardPage({
    required this.data,
    required this.onNavigate,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    final attendanceValues = data.attendance
        .where((item) => item.percentage != null)
        .map((item) => item.percentage!)
        .toList();
    final averageAttendance = attendanceValues.isEmpty
        ? null
        : attendanceValues.reduce((a, b) => a + b) / attendanceValues.length;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Student overview',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppColors.textDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 1100 ? 4 : (width >= 650 ? 2 : 1);
            final cardWidth = (width - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _SummaryCard(
                    title: 'Registered courses',
                    value: '${data.courses.length}',
                    icon: Icons.menu_book_outlined,
                    color: AppColors.primary,
                    onTap: () => onNavigate(2),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _SummaryCard(
                    title: 'Attendance',
                    value: averageAttendance == null
                        ? '-'
                        : '${averageAttendance.toStringAsFixed(1)}%',
                    icon: Icons.fact_check_outlined,
                    color: const Color(0xFF2E7D5B),
                    onTap: () => onNavigate(4),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _SummaryCard(
                    title: 'Graded courses',
                    value:
                        '${data.grades.where((g) => g.points != null).length}',
                    icon: Icons.star_outline_rounded,
                    color: const Color(0xFFD89B25),
                    onTap: () => onNavigate(5),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _SummaryCard(
                    title: 'Current GPA',
                    value: data.gpa?.toStringAsFixed(2) ?? '-',
                    icon: Icons.auto_graph_rounded,
                    color: const Color(0xFF5271C5),
                    onTap: () => onNavigate(5),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Text(
          'Student services',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _WorkflowShortcut(
              title: 'My Profile',
              icon: Icons.account_circle_outlined,
              onTap: () => onNavigate(1),
            ),
            _WorkflowShortcut(
              title: 'Course Registration',
              icon: Icons.how_to_reg_outlined,
              onTap: () => onNavigate(2),
            ),
            _WorkflowShortcut(
              title: 'My Timetable',
              icon: Icons.calendar_month_outlined,
              onTap: () => onNavigate(3),
            ),
            _WorkflowShortcut(
              title: 'Tuition Payments',
              icon: Icons.payments_outlined,
              onTap: () => onNavigate(6),
            ),
            _WorkflowShortcut(
              title: 'Notifications',
              icon: Icons.notifications_outlined,
              onTap: () => onNavigate(7),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 44,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mark attendance',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Scan the QR code shown by your lecturer.',
                        style: TextStyle(color: AppColors.textGrey),
                      ),
                    ],
                  ),
                ),
                FilledButton(onPressed: onScan, child: const Text('Scan')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textGrey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkflowShortcut extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _WorkflowShortcut({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Card(
        child: ListTile(
          onTap: onTap,
          leading: Icon(icon, color: AppColors.primary),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}

class _StudentProfilePage extends StatefulWidget {
  final UserModel? user;

  const _StudentProfilePage({required this.user});

  @override
  State<_StudentProfilePage> createState() => _StudentProfilePageState();
}

class _StudentProfilePageState extends State<_StudentProfilePage> {
  final _service = StudentService();
  late Future<StudentProfile> _profileFuture;
  bool _isUploadingPicture = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = _fetchProfile();
  }

  Future<StudentProfile> _fetchProfile() {
    final studentId = widget.user?.id;
    if (studentId == null) {
      return Future.error(StateError('Please sign in again.'));
    }
    return _service.fetchProfile(studentId);
  }

  void _reload() {
    setState(() => _profileFuture = _fetchProfile());
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _editContact(StudentProfile profile) async {
    final phoneController = TextEditingController(text: profile.phone ?? '');
    final addressController = TextEditingController(
      text: profile.address ?? '',
    );
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit contact information'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone number'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true && widget.user != null) {
      try {
        final message = await _service.updateProfile(
          studentId: widget.user!.id,
          phone: phoneController.text,
          address: addressController.text,
        );
        if (!mounted) return;
        _showMessage(message);
        _reload();
      } catch (error) {
        if (mounted) {
          final message = error is StateError
              ? error.message
              : ApiClient.errorMessage(error);
          _showMessage(message, isError: true);
        }
      }
    }
    phoneController.dispose();
    addressController.dispose();
  }

  Future<void> _changePassword() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    String? errorMessage;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Change password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current password',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (currentController.text.isEmpty) {
                        setDialogState(
                          () => errorMessage = 'Enter your current password',
                        );
                        return;
                      }
                      if (newController.text.length < 6) {
                        setDialogState(
                          () => errorMessage =
                              'New password must be at least 6 characters',
                        );
                        return;
                      }
                      if (newController.text != confirmController.text) {
                        setDialogState(
                          () => errorMessage = 'Passwords do not match',
                        );
                        return;
                      }
                      final studentId = widget.user?.id;
                      if (studentId == null) return;

                      setDialogState(() {
                        saving = true;
                        errorMessage = null;
                      });
                      try {
                        final message = await _service.changePassword(
                          studentId: studentId,
                          currentPassword: currentController.text,
                          newPassword: newController.text,
                        );
                        if (!mounted || !dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        _showMessage(message);
                      } catch (error) {
                        setDialogState(() {
                          saving = false;
                          errorMessage = ApiClient.errorMessage(error);
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update password'),
            ),
          ],
        ),
      ),
    );
    currentController.dispose();
    newController.dispose();
    confirmController.dispose();
  }

  Future<void> _uploadPicture() async {
    final studentId = widget.user?.id;
    if (studentId == null || _isUploadingPicture) return;

    try {
      final selection = ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );
      setState(() => _isUploadingPicture = true);
      final image = await selection;
      if (image == null) return;

      final bytes = await image.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw StateError('Choose an image smaller than 5 MB.');
      }
      final mimeType = _mimeTypeForImage(image);
      final message = await _service.uploadProfilePicture(
        studentId: studentId,
        bytes: bytes,
        fileName: image.name,
        mimeType: mimeType,
      );
      if (!mounted) return;
      _showMessage(message);
      _reload();
    } catch (error) {
      if (mounted) {
        final message = switch (error) {
          StateError() => error.message.toString(),
          PlatformException() => error.message ?? error.code,
          _ => ApiClient.errorMessage(error),
        };
        _showMessage(message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _isUploadingPicture = false);
    }
  }

  String _mimeTypeForImage(XFile image) {
    final mimeType = image.mimeType?.toLowerCase();
    if (mimeType == 'image/jpeg' || mimeType == 'image/jpg') {
      return 'image/jpeg';
    }
    if (mimeType == 'image/png' || mimeType == 'image/webp') {
      return mimeType!;
    }

    final extension = image.name.split('.').last.toLowerCase();
    if (extension == 'jpg' || extension == 'jpeg' || extension == 'jfif') {
      return 'image/jpeg';
    }
    if (extension == 'png') return 'image/png';
    if (extension == 'webp') return 'image/webp';
    throw StateError('Choose a JPG, PNG, or WebP image.');
  }

  Widget _profileInitial(String name) => Center(
    child: Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StudentProfile>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _DashboardError(
                message: ApiClient.errorMessage(snapshot.error!),
                onRetry: _reload,
              ),
            ),
          );
        }

        final profile = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'My Profile',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 38,
                          backgroundColor: AppColors.primaryLight,
                          child: profile.profilePicture == null
                              ? _profileInitial(profile.name)
                              : ClipOval(
                                  child: Image.network(
                                    '${ApiClient.baseUrl}/uploads/${profile.profilePicture}',
                                    width: 76,
                                    height: 76,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        _profileInitial(profile.name),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '@${profile.username}',
                                style: const TextStyle(
                                  color: AppColors.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Upload profile picture',
                          onPressed: _isUploadingPicture
                              ? null
                              : _uploadPicture,
                          icon: _isUploadingPicture
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.photo_camera_outlined),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  _ProfileField(
                    label: 'Student ID',
                    value: profile.id.toString(),
                  ),
                  _ProfileField(label: 'Full name', value: profile.name),
                  _ProfileField(
                    label: 'Phone number',
                    value: profile.phone?.isNotEmpty == true
                        ? profile.phone!
                        : 'Not provided',
                  ),
                  _ProfileField(
                    label: 'Address',
                    value: profile.address?.isNotEmpty == true
                        ? profile.address!
                        : 'Not provided',
                  ),
                  _ProfileField(
                    label: 'Email',
                    value: profile.email?.isNotEmpty == true
                        ? profile.email!
                        : 'Not provided',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _editContact(profile),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit phone and address'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Profile photo: JPG, PNG, or WebP (up to 5 MB).',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textGrey),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _changePassword,
              icon: const Icon(Icons.lock_reset_outlined),
              label: const Text('Change password'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _isUploadingPicture ? null : _uploadPicture,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Upload profile picture'),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileField extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textGrey)),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseRegistrationPage extends StatefulWidget {
  final int? studentId;
  final List<CourseModel> enrolledCourses;
  final VoidCallback onRegistered;

  const _CourseRegistrationPage({
    required this.studentId,
    required this.enrolledCourses,
    required this.onRegistered,
  });

  @override
  State<_CourseRegistrationPage> createState() =>
      _CourseRegistrationPageState();
}

class _CourseRegistrationPageState extends State<_CourseRegistrationPage> {
  late Future<List<CourseModel>> _catalogFuture;
  final _service = StudentService();
  int? _registeringCourseId;

  @override
  void initState() {
    super.initState();
    _catalogFuture = _service.fetchCourseCatalog();
  }

  Future<void> _register(CourseModel course) async {
    final studentId = widget.studentId;
    if (studentId == null) return;

    setState(() => _registeringCourseId = course.id);
    try {
      final message = await _service.registerForCourse(
        studentId: studentId,
        courseId: course.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      widget.onRegistered();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(ApiClient.errorMessage(error))));
    } finally {
      if (mounted) setState(() => _registeringCourseId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enrolledIds = widget.enrolledCourses
        .map((course) => course.id)
        .toSet();
    return FutureBuilder<List<CourseModel>>(
      future: _catalogFuture,
      builder: (context, snapshot) {
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Course Registration',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Browse available courses and register for your subjects.',
              style: TextStyle(color: AppColors.textGrey),
            ),
            const SizedBox(height: 16),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (snapshot.hasError)
              _DashboardError(
                message: ApiClient.errorMessage(snapshot.error!),
                onRetry: () => setState(
                  () => _catalogFuture = _service.fetchCourseCatalog(),
                ),
              )
            else if (snapshot.data!.isEmpty)
              const _EmptyCard(message: 'There are no courses to register for.')
            else
              ...snapshot.data!.map((course) {
                final isEnrolled = enrolledIds.contains(course.id);
                final isRegistering = _registeringCourseId == course.id;
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.primaryLight,
                      child: Icon(
                        Icons.menu_book_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      '${course.code} - ${course.name}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      course.lecturerName ?? 'Lecturer not assigned',
                    ),
                    trailing: isEnrolled
                        ? const Chip(label: Text('Registered'))
                        : FilledButton(
                            onPressed:
                                widget.studentId == null ||
                                    _registeringCourseId != null
                                ? null
                                : () => _register(course),
                            child: isRegistering
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Register'),
                          ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _TimetablePage extends StatefulWidget {
  final int? studentId;

  const _TimetablePage({required this.studentId});

  @override
  State<_TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<_TimetablePage> {
  late Future<List<TimetableModel>> _timetableFuture;

  @override
  void initState() {
    super.initState();
    _timetableFuture = _fetch();
  }

  Future<List<TimetableModel>> _fetch() {
    final studentId = widget.studentId;
    if (studentId == null) {
      return Future.error(StateError('Please sign in again.'));
    }
    return StudentService().fetchTimetable(studentId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<TimetableModel>>(
      future: _timetableFuture,
      builder: (context, snapshot) {
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'My Timetable',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 16),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (snapshot.hasError)
              _DashboardError(
                message: ApiClient.errorMessage(snapshot.error!),
                onRetry: () => setState(() => _timetableFuture = _fetch()),
              )
            else if (snapshot.data!.isEmpty)
              const _EmptyCard(message: 'No classes are scheduled yet.')
            else
              ...snapshot.data!.map(
                (item) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryLight,
                      child: Text(
                        item.day.substring(0, 1),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      '${item.courseCode} - ${item.courseName}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${item.day} · ${item.startTime}–${item.endTime}'
                      '${item.room == null ? '' : ' · Room ${item.room}'}'
                      '${item.lecturerName == null ? '' : '\n${item.lecturerName}'}',
                    ),
                    isThreeLine: item.lecturerName != null,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AttendancePage extends StatelessWidget {
  final List<StudentAttendanceSummary> attendance;
  final VoidCallback onScan;

  const _AttendancePage({required this.attendance, required this.onScan});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'My Attendance',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: onScan,
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text('Scan'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (attendance.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'No attendance records yet.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ...attendance.map((item) {
            final percentage = item.percentage;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: item.lowAttendance
                      ? AppColors.error.withValues(alpha: 0.12)
                      : AppColors.primaryLight,
                  child: Icon(
                    item.lowAttendance
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    color: item.lowAttendance
                        ? AppColors.error
                        : AppColors.primary,
                  ),
                ),
                title: Text(
                  '${item.courseCode} - ${item.courseName}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${item.present} present · ${item.late} late · ${item.absent} absent',
                ),
                trailing: Text(
                  percentage == null
                      ? '-'
                      : '${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: item.lowAttendance
                        ? AppColors.error
                        : AppColors.primary,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _GradesPage extends StatelessWidget {
  final double? gpa;
  final List<StudentGradeSummary> grades;

  const _GradesPage({required this.gpa, required this.grades});

  @override
  Widget build(BuildContext context) {
    final graded = grades.where((grade) => grade.points != null).length;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'My Grades',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          color: AppColors.primary,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_graph_rounded,
                  color: Colors.white,
                  size: 40,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Current GPA',
                        style: TextStyle(color: Colors.white70),
                      ),
                      Text(
                        gpa?.toStringAsFixed(2) ?? '-',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '$graded graded subject${graded == 1 ? '' : 's'}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Subject results',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        if (grades.isEmpty)
          const _EmptyCard(message: 'No grades have been recorded.')
        else
          ...grades.map(
            (grade) => Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: grade.points == null
                      ? AppColors.background
                      : AppColors.primaryLight,
                  child: Text(
                    grade.letter ?? '-',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  '${grade.courseCode} - ${grade.courseName}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  grade.total == null
                      ? 'Not graded yet'
                      : 'Midterm: ${grade.midterm?.toStringAsFixed(1) ?? '-'}'
                            ' · Final: ${grade.finalScore?.toStringAsFixed(1) ?? '-'}'
                            ' · Total: ${grade.total!.toStringAsFixed(1)}',
                ),
                trailing: Text(
                  grade.points == null ? '-' : grade.points!.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NotConfiguredPage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String message;

  const _NotConfiguredPage({
    required this.title,
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Icon(icon, size: 48, color: AppColors.primary),
                const SizedBox(height: 16),
                Text(message, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;

  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _DashboardError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
