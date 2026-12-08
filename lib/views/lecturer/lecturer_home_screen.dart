import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/attendance_qr_payload.dart';
import 'package:ums_app/models/course_model.dart';
import 'package:ums_app/services/course_service.dart';
import 'package:ums_app/viewmodels/auth_viewmodel.dart';

class LecturerHomeScreen extends StatefulWidget {
  const LecturerHomeScreen({super.key});

  @override
  State<LecturerHomeScreen> createState() => _LecturerHomeScreenState();
}

class _LecturerHomeScreenState extends State<LecturerHomeScreen> {
  late Future<List<CourseModel>> _coursesFuture;
  int? _selectedCourseId;

  @override
  void initState() {
    super.initState();
    _coursesFuture = _fetchCourses();
  }

  Future<List<CourseModel>> _fetchCourses() {
    final lecturerId = context.read<AuthViewModel>().user?.id;
    if (lecturerId == null) {
      return Future.error(StateError('Please sign in again.'));
    }
    return CourseService().fetchForLecturer(lecturerId);
  }

  void _retry() {
    setState(() => _coursesFuture = _fetchCourses());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance QR')),
      body: FutureBuilder<List<CourseModel>>(
        future: _coursesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _MessageState(
              message: ApiClient.errorMessage(snapshot.error!),
              buttonLabel: 'Try again',
              onPressed: _retry,
            );
          }

          final courses = snapshot.data ?? const <CourseModel>[];
          if (courses.isEmpty) {
            return const _MessageState(
              message: 'No courses are assigned to your lecturer account.',
            );
          }

          final selectedCourse = courses.firstWhere(
            (course) => course.id == _selectedCourseId,
            orElse: () => courses.first,
          );
          final now = DateTime.now();
          final date =
              '${now.year.toString().padLeft(4, '0')}-'
              '${now.month.toString().padLeft(2, '0')}-'
              '${now.day.toString().padLeft(2, '0')}';
          final qrData = AttendanceQrPayload(
            courseId: selectedCourse.id,
            date: date,
          ).toQrData();

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Show this QR code to your students to record attendance.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 24),
                    DropdownButtonFormField<int>(
                      initialValue: selectedCourse.id,
                      decoration: const InputDecoration(
                        labelText: 'Course',
                        border: OutlineInputBorder(),
                      ),
                      items: courses
                          .map(
                            (course) => DropdownMenuItem(
                              value: course.id,
                              child: Text('${course.code} - ${course.name}'),
                            ),
                          )
                          .toList(),
                      onChanged: (courseId) {
                        if (courseId != null) {
                          setState(() => _selectedCourseId = courseId);
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            QrImageView(
                              data: qrData,
                              size: 240,
                              backgroundColor: Colors.white,
                              semanticsLabel:
                                  'Attendance QR code for ${selectedCourse.code}',
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '${selectedCourse.code} - ${selectedCourse.name}',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text('Valid for $date'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final String message;
  final String? buttonLabel;
  final VoidCallback? onPressed;

  const _MessageState({
    required this.message,
    this.buttonLabel,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (buttonLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onPressed, child: Text(buttonLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
