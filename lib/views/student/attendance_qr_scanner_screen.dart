import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/attendance_qr_payload.dart';
import 'package:ums_app/services/attendance_service.dart';
import 'package:ums_app/viewmodels/auth_viewmodel.dart';

class AttendanceQrScannerScreen extends StatefulWidget {
  const AttendanceQrScannerScreen({super.key});

  @override
  State<AttendanceQrScannerScreen> createState() =>
      _AttendanceQrScannerScreenState();
}

class _AttendanceQrScannerScreenState extends State<AttendanceQrScannerScreen> {
  bool _isLocked = false;
  bool _isComplete = false;
  String? _message;
  bool _messageIsError = false;

  bool get _supportsCamera {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isLocked) return;
    final rawValue = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (rawValue == null) return;

    setState(() {
      _isLocked = true;
      _message = null;
    });

    final payload = AttendanceQrPayload.tryParse(rawValue);
    if (payload == null) {
      _showError('This is not a valid attendance QR code.');
      return;
    }

    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    if (payload.date != today) {
      _showError('This attendance QR code is not valid for today.');
      return;
    }

    final studentId = context.read<AuthViewModel>().user?.id;
    if (studentId == null) {
      _showError('Please sign in again before recording attendance.');
      return;
    }

    try {
      await AttendanceService().markPresent(
        courseId: payload.courseId,
        studentId: studentId,
        date: payload.date,
      );
      if (!mounted) return;
      setState(() {
        _isComplete = true;
        _message = 'Attendance recorded successfully.';
      });
    } catch (error) {
      _showError(ApiClient.errorMessage(error));
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _messageIsError = true;
    });
  }

  void _scanAgain() {
    setState(() {
      _isLocked = false;
      _message = null;
      _messageIsError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan attendance QR')),
      body: !_supportsCamera
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'QR scanning is not supported on this device. '
                  'Use an Android, iOS, macOS, or web camera.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: _isComplete
                        ? _SuccessState(onDone: () => Navigator.pop(context))
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              MobileScanner(onDetect: _onDetect),
                              IgnorePointer(
                                child: Center(
                                  child: Container(
                                    width: 250,
                                    height: 250,
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 3,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          _message ??
                              'Place the lecturer’s QR code inside the frame.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _messageIsError
                                ? Theme.of(context).colorScheme.error
                                : null,
                          ),
                        ),
                        if (_messageIsError) ...[
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _scanAgain,
                            child: const Text('Scan again'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SuccessState extends StatelessWidget {
  final VoidCallback onDone;

  const _SuccessState({required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 88,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Attendance recorded',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onDone, child: const Text('Done')),
          ],
        ),
      ),
    );
  }
}
