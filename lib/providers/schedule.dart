import 'package:flutter/foundation.dart';
import '../models/schedule.dart';
import '../services/schedule_service.dart';

class ScheduleProvider with ChangeNotifier {
  List<Schedule> _schedules = [];
  Schedule? _mySchedule;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;
  
  // Pagination properties
  int _currentPage = 1;
  bool _hasMoreData = true;
  final int _pageSize = 10; // Jumlah item per page

  List<Schedule> get schedules => _schedules;
  Schedule? get mySchedule => _mySchedule;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get error => _error;
  bool get hasMoreData => _hasMoreData;
  int get currentPage => _currentPage;

  List<Schedule> get todaySchedules =>
      _schedules.where((s) => s.isActive).toList();

  // Load schedules with pagination (initial load)
  Future<void> loadSchedules() async {
    _isLoading = true;
    _error = null;
    _currentPage = 1;
    _hasMoreData = true;
    notifyListeners();

    final response = await ScheduleService.getSchedules(
      page: _currentPage,
      limit: _pageSize,
    );

    if (response.success && response.data != null) {
      _schedules = response.data!;
      
      // Cek apakah masih ada data lagi
      if (response.data!.length < _pageSize) {
        _hasMoreData = false;
      }
    } else {
      _error = response.message;
    }

    _isLoading = false;
    notifyListeners();
  }

  // Load more schedules for infinite scroll
  Future<void> loadMoreSchedules() async {
    // Jangan load jika sudah tidak ada data atau sedang loading
    if (!_hasMoreData || _isLoadingMore || _isLoading) return;

    _isLoadingMore = true;
    _error = null;
    notifyListeners();

    _currentPage++;

    final response = await ScheduleService.getSchedules(
      page: _currentPage,
      limit: _pageSize,
    );

    if (response.success && response.data != null) {
      final newSchedules = response.data!;
      
      if (newSchedules.isEmpty || newSchedules.length < _pageSize) {
        _hasMoreData = false;
      }
      
      // Tambahkan data baru ke list yang sudah ada
      _schedules.addAll(newSchedules);
    } else {
      _error = response.message;
      _currentPage--; // Kembalikan page jika gagal
    }

    _isLoadingMore = false;
    notifyListeners();
  }

  Future<void> loadMySchedule() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final response = await ScheduleService.getMySchedule();

    if (response.success && response.data != null) {
      _mySchedule = response.data;
    } else {
      _error = response.message;
    }

    _isLoading = false;
    notifyListeners();
  }

  // Reset pagination state
  void resetPagination() {
    _currentPage = 1;
    _hasMoreData = true;
    _schedules.clear();
    notifyListeners();
  }
}