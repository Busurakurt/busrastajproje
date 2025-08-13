import 'package:flutter/foundation.dart';

enum UserRole { teacher, parent, student }

class Session extends ChangeNotifier {
  UserRole _role;
  Session({UserRole initialRole = UserRole.teacher}) : _role = initialRole;

  UserRole get role => _role;
  bool get isTeacher => _role == UserRole.teacher;

  void setRole(UserRole newRole) {
    if (newRole == _role) return;
    _role = newRole;
    notifyListeners();
  }
}
