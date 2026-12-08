import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/timetable_model.dart';

class TimetableService {
  // day = null means every day
  Future<List<TimetableModel>> fetch({String? day}) async {
    final response = await ApiClient.instance.dio.get(
      '/timetable',
      queryParameters: day == null ? null : {'day': day},
    );
    return (response.data as List)
        .map((e) => TimetableModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<TimetableCourseOption>> fetchCourses() async {
    final response = await ApiClient.instance.dio.get('/courses');
    return (response.data as List)
        .map((e) => TimetableCourseOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Create, update and delete return the server's message
  Future<String> create(Map<String, dynamic> body) async {
    final response = await ApiClient.instance.dio.post('/timetable', data: body);
    return response.data['message'] as String;
  }

  Future<String> update(int id, Map<String, dynamic> body) async {
    final response =
        await ApiClient.instance.dio.put('/timetable/$id', data: body);
    return response.data['message'] as String;
  }

  Future<String> remove(int id) async {
    final response = await ApiClient.instance.dio.delete('/timetable/$id');
    return response.data['message'] as String;
  }
}