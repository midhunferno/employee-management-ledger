/// Editable employee payload sent on `POST` and `PUT` requests.
///
/// Only includes the 6 real database columns — never computed tenure/highlight fields.
class EmployeePayload {
  const EmployeePayload({
    required this.name,
    required this.email,
    required this.designation,
    required this.department,
    required this.joiningDate,
    required this.isActive,
  });

  final String name;
  final String email;
  final String designation;
  final String department;
  final String joiningDate; // ISO YYYY-MM-DD
  final bool isActive;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'email': email.trim(),
    'designation': designation.trim(),
    'department': department.trim(),
    'joining_date': joiningDate.trim(),
    'is_active': isActive,
  };
}
