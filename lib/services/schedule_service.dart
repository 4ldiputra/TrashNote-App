import '../models/schedule.dart';
import '../models/api_response.dart';
import '../utils/constants.dart';
import 'api_service.dart';

class ScheduleService {
  static Future<ApiResponse<List<Schedule>>> getSchedules({
    int page = 1,
    int limit = 10,
  }) async {
    return await ApiService.get<List<Schedule>>(
      '${ApiConstants.schedules}?page=$page&limit=$limit',
      fromJson: (data) => (data as List)
          .map<Schedule>((json) => Schedule.fromJson(json))
          .toList(),
    );
  }

  static Future<ApiResponse<Schedule?>> getMySchedule() async {
    return await ApiService.get<Schedule?>(
      ApiConstants.dashboard,
      fromJson: (data) {
        final schedules = data['schedules'] as List?;
        if (schedules == null || schedules.isEmpty) return null;
        return Schedule.fromJson(schedules.first);
      },
    );
  }
}