import 'package:flutter/foundation.dart';

/// Uygulama oturumu: öğretmen / veli rolleri + (opsiyonel) veli telefonu
enum UserRole { teacher, parent }

class Session extends ChangeNotifier {
  UserRole _role;
  String? _parentPhone;

  Session({
    UserRole initialRole = UserRole.teacher,
    String? parentPhone,
  })  : _role = initialRole,
        _parentPhone = parentPhone?.trim();

  // ---------- Getters
  UserRole get role => _role;
  bool get isTeacher => _role == UserRole.teacher;
  bool get isParent => _role == UserRole.parent;
  String? get parentPhone => _parentPhone;
  String get roleName => _role.name; // "teacher" | "parent"

  // ---------- Setters / Updaters (tek alan)
  void setRole(UserRole newRole) {
    if (newRole == _role) return;
    _role = newRole;
    notifyListeners();
  }

  void setParentPhone(String? phone) {
    final v = phone?.trim();
    if (v == _parentPhone) return;
    _parentPhone = v;
    notifyListeners();
  }

  /// Birden fazla alanı tek bildirimle güncelle
  void apply({UserRole? role, String? parentPhone, bool notify = true}) {
    var changed = false;
    if (role != null && role != _role) {
      _role = role;
      changed = true;
    }
    final v = parentPhone?.trim();
    if (v != null && v != _parentPhone) {
      _parentPhone = v;
      changed = true;
    }
    if (changed && notify) notifyListeners();
  }

  // ---------- Serileştirme (Firestore/Local için pratik)
  Map<String, dynamic> toMap() => {
        'role': _role.name, // "teacher" | "parent"
        'parentPhone': _parentPhone, // null olabilir
      };

  factory Session.fromMap(Map<String, dynamic>? map) {
    final roleStr = (map?['role'] as String?) ?? 'teacher';
    final role = roleStr == 'parent' ? UserRole.parent : UserRole.teacher;
    return Session(
      initialRole: role,
      parentPhone: map?['parentPhone'] as String?,
    );
  }

  /// Oturumu varsayılana döndür (çıkış sonrası kullanışlı)
  void clear() {
    _role = UserRole.teacher;
    _parentPhone = null;
    notifyListeners();
  }
}
