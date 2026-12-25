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

  /// 4-digit joining year shown in the left ledger column.
  String get joiningYear {
    final parts = joiningDate.split('-');
    return parts.isNotEmpty && parts.first.length == 4 ? parts.first : joiningDate;
  }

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

  /// Formats ISO `YYYY-MM-DD` as `25 Sep 2020`.
  static String formatIsoDateLabel(String isoDate, {bool uppercase = false}) {
    final parts = isoDate.split('-');
    if (parts.length != 3) {
      return uppercase ? isoDate.toUpperCase() : isoDate;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null || month < 1 || month > 12) {
      return uppercase ? isoDate.toUpperCase() : isoDate;
    }
    final monthLabel = _monthNames[month - 1];
    final formatted = '$day $monthLabel $year';
    return uppercase ? formatted.toUpperCase() : formatted;
  }

  String get formattedJoiningDate => formatIsoDateLabel(joiningDate);

  /// Subtitle rendered beneath the employee's name in the five-year line list.
  String ledgerSubtitle({String? cutoffDate}) {
    if (!isActive) {
      return '$designation · Inactive';
    }
    if (!isHighlighted && cutoffDate != null && joiningDate == cutoffDate) {
      return '$designation · exactly 5 years';
    }
    if (!isHighlighted) {
      final remainingMonths = 60 - ((tenureYears * 12) + tenureMonths);
      if (remainingMonths >= 1 && remainingMonths <= 12) {
        final unit = remainingMonths == 1 ? 'month' : 'months';
        return '$designation · $remainingMonths $unit to go';
      }
    }
    return designation;
  }
}
