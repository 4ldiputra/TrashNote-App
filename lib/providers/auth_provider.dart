import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  User? _user;
  bool _isAuthenticated = false;
  bool _isLoading = false;

  User? get user => _user;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    final token = await ApiService.getToken();
    if (token != null) {
      final response = await AuthService.getUser();
      if (response.success && response.data != null) {
        _user = response.data;
        _isAuthenticated = true;
      } else {
        await ApiService.removeToken();
        _isAuthenticated = false;
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    final response = await AuthService.login(email: email, password: password);
    
    if (response.success && response.data != null) {
      final data = response.data!;
      await ApiService.setToken(data['access_token']);
      _user = User.fromJson(data['user']);
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return null; // Success
    }

    _isLoading = false;
    notifyListeners();
    return response.message;
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? phone,
    String? address,
    String? rtRw,
  }) async {
    _isLoading = true;
    notifyListeners();

    final response = await AuthService.register(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      phone: phone,
      address: address,
      rtRw: rtRw,
    );

    if (response.success && response.data != null) {
      final data = response.data!;
      await ApiService.setToken(data['access_token']);
      _user = User.fromJson(data['user']);
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return null; // Success
    }

    _isLoading = false;
    notifyListeners();
    return response.message;
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await AuthService.logout();
    _user = null;
    _isAuthenticated = false;
    
    _isLoading = false;
    notifyListeners();
  }
}