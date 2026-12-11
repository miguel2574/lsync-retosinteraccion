enum Role { student, instructor }

class AppUser {
  const AppUser({required this.id, required this.name, required this.role});

  final String id;
  final String name;
  final Role role;

  bool get isInstructor => role == Role.instructor;
}
