import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/dashboard_model.dart';

class DashboardService {
  // No departmentId = whole university (Admin).
  // With departmentId = one department (Department Head).
  Future<DashboardModel> fetch({int? departmentId}) async {
    final response = await ApiClient.instance.dio.get(
      '/dashboard',
      queryParameters:
          departmentId == null ? null : {'department_id': departmentId},
    );
    return DashboardModel.fromJson(response.data as Map<String, dynamic>);
  }
}