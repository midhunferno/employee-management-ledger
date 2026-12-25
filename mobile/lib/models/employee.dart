/// Immutable employee model mirroring the Laravel `EmployeeResource` response.
///
/// Tenure (`tenureYears`, `tenureMonths`) and highlight status (`isHighlighted`)
/// come directly from the backend API and are NEVER recomputed in Flutter.
class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.email,
    required this.designation,
    required this.department,
    required this.joiningDate,
    required this.isActive,
    required this.tenureYears,
    required this.tenureMonths,
    required this.isHighlighted,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String email;
  final String designation;
  final String department;
  final String joiningDate; // ISO YYYY-MM-DD
  final bool isActive;
  final int tenureYears;
  final int tenureMonths;
  final bool isHighlighted;
  final String? createdAt;
  final String? updatedAt;

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  factory Employee.fromJson(Map<String, dynamic> json) {
    final idValue = json['id'];
    final yearsValue = json['tenure_years'];
    final monthsValue = json['tenure_months'];
    final isActiveValue = json['is_active'];
    final isHighlightedValue = json['is_highlighted'];

    if (idValue is! int ||
        yearsValue is! int ||
        monthsValue is! int ||
        isActiveValue is! bool ||
        isHighlightedValue is! bool) {
      throw const FormatException('Unexpected employee field types from API.');
    }

    return Employee(
      id: idValue,
      name: json['name'] as String,
      email: json['email'] as String,
      designation: json['designation'] as String,
      department: json['department'] as String,
      joiningDate: json['joining_date'] as String,
      isActive: isActiveValue,
      tenureYears: yearsValue,
      tenureMonths: monthsValue,
      isHighlighted: isHighlightedValue,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  /// Displays tenure in the exact compact ledger format, e.g. "6y 3m".
  String get tenureLabel => '${tenureYears}y ${tenureMonths}m';

  String get statusLabel => isActive ? 'Active' : 'Inactive';

  /// Safe 1–2 uppercase character initials derived from `name`.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Formats ISO `YYYY-MM-DD` as `25 Sep 2020` without any `DateTime.now()` math.
  String get formattedJoiningDate {
    final parts = joiningDate.split('-');
    if (parts.length != 3) {
      return joiningDate;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null || month < 1 || month > 12) {
      return joiningDate;
    }
    return '$day ${_monthNames[month - 1]} $year';
  }

  /// Ratio on a fixed 0–10y horizontal timeline (`5y` marker sits at `0.5`).
  ///
  /// When the backend marks an employee as highlighted right at `5y 0m`
  /// (i.e., 5 years + 1 day), nudge the bar slightly past `0.5` so the visual
  /// unmistakably crosses the 5-year threshold line.
  double get timelineProgress {
    if (isHighlighted && tenureYears == 5 && tenureMonths == 0) {
      return 0.515;
    }
    final years = tenureYears + (tenureMonths / 12.0);
    return (years / 10.0).clamp(0.0, 1.0);
  }

  /// Ring fill ratio toward the 5-year milestone (`1.0` for veterans or >= 5y).
  /// Derived strictly from backend `tenure_years`, `tenure_months`, `is_highlighted`.
  double get tenureRingProgress {
    if (isHighlighted) {
      return 1.0;
    }
    final totalMonths = (tenureYears * 12) + tenureMonths;
    return (totalMonths / 60.0).clamp(0.0, 1.0);
  }

  /// Displays remaining months when an active non-veteran is within 12 months
  /// of the 5-year milestone; otherwise shows the formatted joining date.
  String get tenureCaption {
    if (isActive && !isHighlighted) {
      final remainingMonths = 60 - ((tenureYears * 12) + tenureMonths);
      if (remainingMonths >= 1 && remainingMonths <= 12) {
        final unit = remainingMonths == 1 ? 'month' : 'months';
        return '$remainingMonths $unit to 5-year mark';
      }
    }
    return 'Joined $formattedJoiningDate';
  }
}
