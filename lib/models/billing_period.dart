import 'package:iuran_sampah_app/utils/helpers.dart';

class BillingPeriod {
  final int id;
  final int month;
  final int year;
  final double amount;
  final DateTime dueDate;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;

  BillingPeriod({
    required this.id,
    required this.month,
    required this.year,
    required this.amount,
    required this.dueDate,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BillingPeriod.fromJson(Map<String, dynamic> json) {
    return BillingPeriod(
      id: json['id'],
      month: json['month'],
      year: json['year'],
      amount: double.parse(json['amount'].toString()),
      dueDate: DateTime.parse(json['due_date']),
      description: json['description'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  String get periodName {
    return '${Helpers.getMonthName(month)} $year';
  }
}