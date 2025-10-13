class Schedule {
  final int id;
  final String day;
  final String time;
  final String area;
  final String? rtRw;
  final String? description;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Schedule({
    required this.id,
    required this.day,
    required this.time,
    required this.area,
    this.rtRw,
    this.description,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Schedule.fromJson(Map<String, dynamic> json) {
  return Schedule(
    id: json['id'],
    day: json['pickup_day'] ?? '',
    time: json['pickup_time'] ?? '',
    area: json['area'] ?? '',
    rtRw: json['rt_rw'],
    description: json['description'] ?? '',
    isActive: json['is_active'] ?? true,
    createdAt: DateTime.parse(json['created_at']),
    updatedAt: DateTime.parse(json['updated_at']),
  );
}


  String get dayName {
    switch (day.toLowerCase()) {
      case 'monday':
        return 'Senin';
      case 'tuesday':
        return 'Selasa';
      case 'wednesday':
        return 'Rabu';
      case 'thursday':
        return 'Kamis';
      case 'friday':
        return 'Jumat';
      case 'saturday':
        return 'Sabtu';
      case 'sunday':
        return 'Minggu';
      default:
        return day;
    }
  }

  bool get isToday {
    final now = DateTime.now();
    final todayWeekday = now.weekday;
    
    switch (day.toLowerCase()) {
      case 'monday':
        return todayWeekday == 1;
      case 'tuesday':
        return todayWeekday == 2;
      case 'wednesday':
        return todayWeekday == 3;
      case 'thursday':
        return todayWeekday == 4;
      case 'friday':
        return todayWeekday == 5;
      case 'saturday':
        return todayWeekday == 6;
      case 'sunday':
        return todayWeekday == 7;
      default:
        return false;
    }
  }
}