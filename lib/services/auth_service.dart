import '../models/user.dart';
import '../models/api_response.dart';
import '../utils/constants.dart';
import 'api_service.dart';

class AuthService {
  static Future<ApiResponse<Map<String, dynamic>>> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
    String? address,
    String? rtRw,
  }) async {
    return await ApiService.post<Map<String, dynamic>>(
      ApiConstants.register,
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (phone != null) 'phone': phone,
        if (address != null) 'address': address,
        if (rtRw != null) 'rt_rw': rtRw,
      },
      fromJson: (data) => data,
    );
  }

  static Future<ApiResponse<Map<String, dynamic>>> login({
    required String email,
    required String password,
  }) async {
    return await ApiService.post<Map<String, dynamic>>(
      ApiConstants.login,
      body: {
        'email': email,
        'password': password,
      },
      fromJson: (data) => data,
    );
  }

  static Future<ApiResponse<String>> logout() async {
    final response = await ApiService.post<String>(
      ApiConstants.logout,
      fromJson: (data) => data.toString(),
    );
    
    if (response.success) {
      await ApiService.removeToken();
    }
    
    return response;
  }

  static Future<ApiResponse<User>> getUser() async {
    return await ApiService.get<User>(
      ApiConstants.user,
      fromJson: (data) => User.fromJson(data),
    );
  }
}