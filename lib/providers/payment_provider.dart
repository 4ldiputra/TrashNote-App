import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/payment.dart';
import '../models/billing_period.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class PaymentProvider with ChangeNotifier {
  List<Payment> _payments = [];
  Payment? _currentBill;
  BillingPeriod? _currentPeriod;
  bool _isLoading = false;
  String? _error;

  List<Payment> get payments => _payments;
  Payment? get currentBill => _currentBill;
  BillingPeriod? get currentPeriod => _currentPeriod;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Check if current bill exists and needs payment
  bool get needsPayment {
    if (_currentPeriod == null) return false;
    
    // If no payment record exists, user needs to pay
    if (_currentBill == null) return true;
    
    // If payment exists, check if it's verified
    return _currentBill!.needsPayment;
  }

  // Check if current bill can be uploaded
  bool get canUploadPayment {
    if (_currentPeriod == null) return false;
    
    // If no payment record exists, user can upload
    if (_currentBill == null) return true;
    
    // If payment exists, check if it can be uploaded
    return _currentBill!.canUpload;
  }

  Future<void> loadCurrentBill() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final response = await ApiService.get<Map<String, dynamic>>(
      ApiConstants.currentBill,
      fromJson: (data) => data,
    );

    if (response.success && response.data != null) {
      final data = response.data!;
      
      // Always get the current active billing period
      if (data['billing_period'] != null) {
        _currentPeriod = BillingPeriod.fromJson(data['billing_period']);
      } else {
        _currentPeriod = null;
      }
      
      // Get payment status for current period
      if (data['payment'] != null) {
        _currentBill = Payment.fromJson(data['payment']);
      } else {
        _currentBill = null;
      }
      
      // Special handling: If current payment is verified, 
      // check if there's a next period available
      if (_currentBill != null && _currentBill!.isVerified) {
        await _checkForNextPeriod();
      }
    } else {
      _error = response.message;
      _currentBill = null;
      _currentPeriod = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  // Check if there's a next billing period after current verified payment
  Future<void> _checkForNextPeriod() async {
    try {
      final response = await ApiService.get<Map<String, dynamic>>(
        '${ApiConstants.currentBill}?check_next=true',
        fromJson: (data) => data,
      );

      if (response.success && response.data != null) {
        final data = response.data!;
        
        // If there's a next period available
        if (data['next_billing_period'] != null) {
          _currentPeriod = BillingPeriod.fromJson(data['next_billing_period']);
          
          // Check if user already has payment for next period
          if (data['next_payment'] != null) {
            _currentBill = Payment.fromJson(data['next_payment']);
          } else {
            _currentBill = null; // No payment yet for next period
          }
        }
        // If no next period, keep current verified payment
      }
    } catch (e) {
      // If there's an error checking next period, keep current state
      debugPrint('Error checking next period: $e');
    }
  }

  Future<void> loadPaymentHistory() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final response = await ApiService.get<List<dynamic>>(
      ApiConstants.payments,
      fromJson: (data) => data,
    );

    if (response.success && response.data != null) {
      _payments = response.data!
          .map<Payment>((json) => Payment.fromJson(json))
          .toList();
      
      // Sort by date, newest first
      _payments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else {
      _error = response.message;
      _payments = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String?> uploadPayment({
    required int billingPeriodId,
    required double amount,
    required DateTime paymentDate,
    required File proofImage,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final response = await ApiService.postMultipart<Map<String, dynamic>>(
      ApiConstants.payments,
      fields: {
        'billing_period_id': billingPeriodId.toString(),
        'amount': amount.toString(),
        'payment_date': paymentDate.toIso8601String().split('T')[0],
      },
      file: proofImage,
      fileKey: 'proof_image',
      fromJson: (data) => data,
    );

    if (response.success) {
      // Refresh data after successful upload
      await Future.wait([
        loadCurrentBill(),
        loadPaymentHistory(),
      ]);
      
      _isLoading = false;
      notifyListeners();
      return null; // Success
    }

    _isLoading = false;
    notifyListeners();
    return response.message;
  }

  // Method to manually check for updates (for use in dashboard refresh)
  Future<void> refreshData() async {
    await Future.wait([
      loadCurrentBill(),
      loadPaymentHistory(),
    ]);
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void reset() {
    _payments = [];
    _currentBill = null;
    _currentPeriod = null;
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}