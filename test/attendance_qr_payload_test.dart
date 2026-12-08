import 'package:flutter_test/flutter_test.dart';
import 'package:ums_app/models/attendance_qr_payload.dart';

void main() {
  test('round trips a supported attendance QR payload', () {
    const payload = AttendanceQrPayload(courseId: 7, date: '2026-12-05');

    expect(
      AttendanceQrPayload.tryParse(payload.toQrData()),
      isA<AttendanceQrPayload>()
          .having((value) => value.courseId, 'courseId', 7)
          .having((value) => value.date, 'date', '2026-12-05'),
    );
  });

  test('rejects invalid and unsupported QR payloads', () {
    expect(AttendanceQrPayload.tryParse('not json'), isNull);
    expect(
      AttendanceQrPayload.tryParse(
        '{"type":"other","version":1,"course_id":7,"date":"2026-12-05"}',
      ),
      isNull,
    );
    expect(
      AttendanceQrPayload.tryParse(
        '{"type":"ums_attendance","version":1,"course_id":7,"date":"2026-02-30"}',
      ),
      isNull,
    );
  });
}
