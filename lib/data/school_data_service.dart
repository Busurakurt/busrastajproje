import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:stajprojem/student.dart';

class SchoolDataService {
  SchoolDataService({required this.classId});
  final String classId;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------------- DUYURULAR ----------------
  Stream<List<String>> announcementsStream() {
    return _db
        .collection('classes')
        .doc(classId)
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) {
              final data = d.data() as Map<String, dynamic>? ?? {};
              return (data['text'] as String?)?.trim() ?? '';
            })
            .where((t) => t.isNotEmpty)
            .toList());
  }

  Future<void> addAnnouncement(String text) async {
    await _db
        .collection('classes')
        .doc(classId)
        .collection('announcements')
        .add({'text': text, 'createdAt': FieldValue.serverTimestamp()});
  }

  // ---------------- ÖĞRENCİLER ----------------
  Stream<List<Student>> studentsStream() {
    return _db
        .collection('classes')
        .doc(classId)
        .collection('students')
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final data = d.data() as Map<String, dynamic>? ?? {};
              final p = data['attendancePercent'];
              final double frac = (p is num)
                  ? (p > 1 ? p / 100.0 : p.toDouble())
                  : double.tryParse(p?.toString() ?? '') ?? 0.0;

              return Student(
                id: d.id,
                name: (data['name'] ?? '').toString(),
                studentNo: (data['studentNo'] ?? '').toString(),
                className: (data['className'] ?? '').toString(),
                parentName: (data['parentName'] ?? '').toString(),
                parentPhone: (data['parentPhone'] ?? '').toString(),
                email: (data['email'] ?? '').toString(),
                attendancePercent: frac,
              );
            }).toList());
  }

  // ---------------- TAKVİM ----------------
  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Stream<List<CalendarEvent>> dayEventsStream(DateTime day) {
    final key = _dayKey(day);
    return _db
        .collection('classes')
        .doc(classId)
        .collection('calendar')
        .doc(key)
        .collection('events')
        .orderBy('createdAt')
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final data = d.data() as Map<String, dynamic>? ?? {};
              return CalendarEvent(
                  id: d.id, text: (data['text'] ?? '').toString());
            }).toList());
  }

  Future<void> addEvent(DateTime day, String text) async {
    final key = _dayKey(day);
    await _db
        .collection('classes')
        .doc(classId)
        .collection('calendar')
        .doc(key)
        .collection('events')
        .add({'text': text, 'createdAt': FieldValue.serverTimestamp()});
  }

  Future<void> editEvent(DateTime day, String id, String text) async {
    final key = _dayKey(day);
    await _db
        .collection('classes')
        .doc(classId)
        .collection('calendar')
        .doc(key)
        .collection('events')
        .doc(id)
        .update({'text': text});
  }

  Future<void> deleteEvent(DateTime day, String id) async {
    final key = _dayKey(day);
    await _db
        .collection('classes')
        .doc(classId)
        .collection('calendar')
        .doc(key)
        .collection('events')
        .doc(id)
        .delete();
  }

  // ---------------- ÖRNEK ÖĞRENCİ ----------------
  Future<void> addDummyStudent() async {
    await _db.collection('classes').doc(classId).collection('students').add({
      'name': 'TEST ÖĞRENCİ',
      'studentNo': '999',
      'className': classId,
      'parentName': 'TEST VELİ',
      'parentPhone': '5550000000',
      'email': 'test@example.com',
      'attendancePercent': 95,
    });
  }

  // ===================== ÖDEVLER =====================
  Stream<List<Homework>> homeworksStream({bool onlyUpcoming = false}) {
    Query q = _db
        .collection('classes')
        .doc(classId)
        .collection('homeworks')
        .orderBy('dueDate');
    if (onlyUpcoming) {
      q = (q as Query<Map<String, dynamic>>).where(
        'dueDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(
            DateTime.now().subtract(const Duration(days: 1))),
      );
    }
    return q.snapshots().map((snap) => snap.docs.map((d) {
          final data = (d.data() as Map?)?.cast<String, dynamic>() ??
              <String, dynamic>{};
          final ts = data['dueDate'];
          DateTime? due;
          if (ts is Timestamp) {
            due = ts.toDate();
          } else if (ts is String) {
            try {
              due = DateTime.parse(ts);
            } catch (_) {}
          }
          final createdTs = data['createdAt'];
          DateTime? createdAt;
          if (createdTs is Timestamp) createdAt = createdTs.toDate();

          return Homework(
            id: d.id,
            title: (data['title'] ?? '').toString(),
            description: (data['description'] ?? '').toString(),
            dueDate: due,
            createdAt: createdAt,
          );
        }).toList());
  }

  Future<void> addHomework({
    required String title,
    String? description,
    required DateTime dueDate,
  }) async {
    await _db.collection('classes').doc(classId).collection('homeworks').add({
      'title': title.trim(),
      'description': (description ?? '').trim(),
      'dueDate': Timestamp.fromDate(dueDate),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> editHomework(
    String id, {
    String? title,
    String? description,
    DateTime? dueDate,
  }) async {
    final update = <String, dynamic>{};
    if (title != null) update['title'] = title.trim();
    if (description != null) update['description'] = description.trim();
    if (dueDate != null) update['dueDate'] = Timestamp.fromDate(dueDate);
    if (update.isEmpty) return;
    await _db
        .collection('classes')
        .doc(classId)
        .collection('homeworks')
        .doc(id)
        .update(update);
  }

  Future<void> deleteHomework(String id) async {
    await _db
        .collection('classes')
        .doc(classId)
        .collection('homeworks')
        .doc(id)
        .delete();
  }

  // ===================== VELİ–ÖĞRENCİ BAĞLANTI =====================
  Future<void> updateStudentParentContactAndAutolink({
    required String studentId,
    String? parentName,
    String? parentPhone,
    String? parentEmail,
  }) async {
    final stuRef = _db
        .collection('classes')
        .doc(classId)
        .collection('students')
        .doc(studentId);

    final update = <String, dynamic>{
      if (parentName != null) 'parentName': parentName.trim(),
      if (parentPhone != null) 'parentPhone': parentPhone.trim(),
      if (parentEmail != null) 'email': parentEmail.trim(),
    };
    await stuRef.set(update, SetOptions(merge: true));

    String? uid;
    if ((parentPhone ?? '').trim().isNotEmpty) {
      final qp = await _db
          .collection('users')
          .where('role', isEqualTo: 'parent')
          .where('classId', isEqualTo: classId)
          .where('parentPhone', isEqualTo: parentPhone!.trim())
          .limit(1)
          .get();
      if (qp.docs.isNotEmpty) uid = qp.docs.first.id;
    }
    if (uid == null && (parentEmail ?? '').trim().isNotEmpty) {
      final qe = await _db
          .collection('users')
          .where('role', isEqualTo: 'parent')
          .where('classId', isEqualTo: classId)
          .where('email', isEqualTo: parentEmail!.trim())
          .limit(1)
          .get();
      if (qe.docs.isNotEmpty) uid = qe.docs.first.id;
    }
    if (uid != null) {
      await linkParentToStudent(studentId: studentId, parentUid: uid);
    }
  }

  Future<void> linkParentToStudent({
    required String studentId,
    required String parentUid,
  }) async {
    final userRef = _db.collection('users').doc(parentUid);
    final stuRef = _db
        .collection('classes')
        .doc(classId)
        .collection('students')
        .doc(studentId);

    final userSnap = await userRef.get();
    if (!userSnap.exists) {
      throw Exception('Parent user not found: $parentUid');
    }
    final u = (userSnap.data() as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};
    final parentName = (u['name'] ?? '').toString();
    final parentPhone = (u['parentPhone'] ?? u['phone'] ?? '').toString();
    final parentEmail = (u['email'] ?? '').toString();

    final batch = _db.batch();
    batch.set(
        userRef,
        {
          'role': u['role'] ?? 'parent',
          'classId': u['classId'] ?? classId,
          'children': FieldValue.arrayUnion([
            {'classId': classId, 'studentId': studentId}
          ])
        },
        SetOptions(merge: true));

    batch.update(stuRef, {
      'parentUid': parentUid,
      if (parentName.isNotEmpty) 'parentName': parentName,
      if (parentPhone.isNotEmpty) 'parentPhone': parentPhone,
      if (parentEmail.isNotEmpty) 'email': parentEmail,
    });

    await batch.commit();
  }

  Future<void> unlinkParentFromStudent({required String studentId}) async {
    final stuRef = _db
        .collection('classes')
        .doc(classId)
        .collection('students')
        .doc(studentId);
    final stuSnap = await stuRef.get();
    final data = (stuSnap.data() as Map?)?.cast<String, dynamic>();
    final parentUid = (data?['parentUid'] ?? '').toString();
    if (parentUid.isEmpty) return;
    final userRef = _db.collection('users').doc(parentUid);

    final batch = _db.batch();
    batch.update(stuRef, {'parentUid': FieldValue.delete()});
    batch.set(
        userRef,
        {
          'children': FieldValue.arrayRemove([
            {'classId': classId, 'studentId': studentId}
          ])
        },
        SetOptions(merge: true));
    await batch.commit();
  }

  // Veliler listesi
  Stream<List<ParentContact>> parentsLinkedStream() {
    final stuRef =
        _db.collection('classes').doc(classId).collection('students');
    return stuRef.snapshots().asyncMap((snap) async {
      final students = snap.docs;
      final uidSet = <String>{};
      for (final d in students) {
        final data = d.data() as Map<String, dynamic>? ?? {};
        final uid = (data['parentUid'] ?? '').toString().trim();
        if (uid.isNotEmpty) uidSet.add(uid);
      }

      final usersMap = <String, Map<String, dynamic>>{};
      if (uidSet.isNotEmpty) {
        final uidList = uidSet.toList();
        const chunk = 10;
        for (var i = 0; i < uidList.length; i += chunk) {
          final part = uidList.sublist(
              i, i + chunk > uidList.length ? uidList.length : i + chunk);
          final qs = await _db
              .collection('users')
              .where(FieldPath.documentId, whereIn: part)
              .get();
          for (final u in qs.docs) {
            usersMap[u.id] = (u.data() as Map?)?.cast<String, dynamic>() ?? {};
          }
        }
      }

      final res = <ParentContact>[];
      for (final d in students) {
        final s = (d.data() as Map?)?.cast<String, dynamic>() ?? {};
        final uid = (s['parentUid'] ?? '').toString();
        final user = usersMap[uid];
        final name = (user?['name'] ?? s['parentName'] ?? '').toString();
        final phone =
            (user?['parentPhone'] ?? user?['phone'] ?? s['parentPhone'] ?? '')
                .toString();
        final email = (user?['email'] ?? s['email'] ?? '').toString();
        if (name.isEmpty && phone.isEmpty && email.isEmpty) continue;
        res.add(ParentContact(
          id: uid.isNotEmpty ? uid : 'student-${d.id}',
          name: name.isEmpty ? 'Veli' : name,
          phone: phone,
          email: email,
          studentId: d.id,
          studentName: (s['name'] ?? '').toString(),
        ));
      }
      return res;
    });
  }
}

// ==== Modeller ====
class CalendarEvent {
  CalendarEvent({required this.id, required this.text});
  final String id;
  final String text;
}

class Homework {
  Homework({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    this.createdAt,
  });
  final String id;
  final String title;
  final String description;
  final DateTime? dueDate;
  final DateTime? createdAt;
}

class ParentContact {
  ParentContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    this.studentId,
    this.studentName,
  });
  final String id;
  final String name;
  final String phone;
  final String email;
  final String? studentId;
  final String? studentName;
}
