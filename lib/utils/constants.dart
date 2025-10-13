import 'package:flutter/cupertino.dart';

class ApiConstants {
  // Base URL
  static const String baseUrl = 'http://10.0.2.2:8000/api';

 // Android emulator
  // static const String baseUrl = 'http://localhost:8000/api'; // iOS simulator
  // static const String baseUrl = 'https://your-domain.com/api'; // Production
  
  // Auth endpoints
  static const String login = '$baseUrl/login';
  static const String register = '$baseUrl/register';
  static const String logout = '$baseUrl/logout';
  static const String user = '$baseUrl/user';
  
  // App endpoints
  static const String dashboard = '$baseUrl/dashboard';
  static const String payments = '$baseUrl/payments';
  static const String currentBill = '$baseUrl/current-bill';
  static const String schedules = '$baseUrl/schedules';
}

class AppColors {
  static const primary = Color(0xFF2E7D32);
  static const secondary = Color(0xFF4CAF50);
  static const accent = Color(0xFF81C784);
  static const background = Color(0xFFF1F8E9);
  static const surface = Color(0xFFFFFFFF);
  static const error = Color(0xFFD32F2F);
  static const warning = Color(0xFFFF9800);
  static const success = Color(0xFF4CAF50);
}

class AppStrings {
  static const appName = 'Iuran Sampah';
  static const login = 'Masuk';
  static const register = 'Daftar';
  static const email = 'Email';
  static const password = 'Password';
  static const name = 'Nama Lengkap';
  static const phone = 'No. Telepon';
  static const address = 'Alamat';
  static const rtRw = 'RT/RW';
}