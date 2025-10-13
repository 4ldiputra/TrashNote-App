import 'package:iuran_sampah_app/models/billing_period.dart';

class Payment {
  final int id;
  final int userId;
  final int billingPeriodId;
  final double amount;
  final DateTime? paymentDate;
  final String? proofImage;
  final String status;
  final int? verifiedBy;
  final DateTime? verifiedAt;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final BillingPeriod? billingPeriod;

  Payment({
    required this.id,
    required this.userId,
    required this.billingPeriodId,
    required this.amount,
    this.paymentDate,
    this.proofImage,
    required this.status,
    this.verifiedBy,
    this.verifiedAt,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.billingPeriod,
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'],
      userId: json['user_id'],
      billingPeriodId: json['billing_period_id'],
      amount: double.parse(json['amount'].toString()),
      paymentDate: json['payment_date'] != null 
          ? DateTime.parse(json['payment_date'])
          : null,
      proofImage: json['proof_image'],
      status: json['status'],
      verifiedBy: json['verified_by'],
      verifiedAt: json['verified_at'] != null 
          ? DateTime.parse(json['verified_at'])
          : null,
      notes: json['notes'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      billingPeriod: json['billing_period'] != null 
          ? BillingPeriod.fromJson(json['billing_period'])
          : null,
    );
  }

  
  bool get isSubmitted => proofImage != null && paymentDate != null;
  bool get isPending => status == 'pending' && isSubmitted;
  bool get isVerified => status == 'verified';
  bool get isRejected => status == 'rejected';
  bool get canUpload => !isSubmitted && !isVerified;
  bool get needsPayment => !isVerified;
}