import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:stajprojem/student.dart';
import 'package:stajprojem/data/models.dart';

class SchoolDataService {
  SchoolDataService({required this.classId});
  final String classId;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ========================= DUYURULAR =========================
  Stream<List<String>> announcementsStream() {
    final q = _db
        .collection('classes')
        .doc(classId)
        .collection('announcements')
        .orderBy('createdAt', descending: true);

    return q
        .snapshots(includeMetadataChanges: true)
        .where((snap) => !snap.metadata.hasPendingWrites)
        .map((snap) => snap.docs
            .map((d) {
              final data = d.data();
              if (data['createdAt'] == null) return '';
              return (data['text'] as String?)?.trim() ?? '';
            })
            .where((t) => t.isNotEmpty)
            .toList(growable: false))
        .distinct(listEquals);
  }

  Future<void> addAnnouncement(String text) async {
    await _db
        .collection('classes')
        .doc(classId)
        .collection('announcements')
        .add({
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ========================= ÖĞRENCİLER =========================
  Stream<List<Student>> studentsStream() {
    return _db
        .collection('classes')
        .doc(classId)
        .collection('students')
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final data = d.data();

              final p = data['attendancePercent'];
              final double frac = (p is num)
                  ? (p > 1 ? p / 100.0 : p.toDouble())
                  : double.tryParse(p?.toString() ?? '') ?? 0.0;

              return Student(
                id: d.id,
                name: (data['name'] ?? '').toString(),
                studentNo: (data['studentNo'] as String?)?.toString() ?? '',
                className: (data['className'] as String?)?.toString() ?? '',
                parentName: (data['parentName'] as String?)?.toString() ?? '',
                parentPhone: (data['parentPhone'] as String?)?.toString() ?? '',
                email: (data['email'] as String?)?.toString() ?? '',
                attendancePercent: frac,
              );
            }).toList());
  }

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

  // ========================= TAKVİM =========================
  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DateTime _parseDayKey(String id) {
    final p = id.split('-');
    final y = int.tryParse(p[0]) ?? DateTime.now().year;
    final m = int.tryParse(p[1]) ?? 1;
    final d = int.tryParse(p[2]) ?? 1;
    return DateTime(y, m, d);
  }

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
              final data = d.data();
              return CalendarEvent(
                id: d.id,
                text: (data['text'] ?? '').toString(),
              );
            }).toList());
  }

  Stream<Set<DateTime>> eventDaysInRangeStream(DateTime from, DateTime to) {
    final startKey = _dayKey(DateTime(from.year, from.month, from.day));
    final endKey = _dayKey(DateTime(to.year, to.month, to.day));

    return _db
        .collection('classes')
        .doc(classId)
        .collection('calendar')
        .orderBy(FieldPath.documentId)
        .startAt([startKey])
        .endAt([endKey])
        .snapshots()
        .map((qs) {
          final set = <DateTime>{};
          for (final d in qs.docs) {
            final data = d.data();
            final count = (data['eventCount'] as num?)?.toInt() ?? 0;
            if (count > 0) set.add(_parseDayKey(d.id));
          }
          return set;
        });
  }

  Future<void> addEvent(DateTime day, String text) async {
    final key = _dayKey(day);
    final dayDoc =
        _db.collection('classes').doc(classId).collection('calendar').doc(key);
    final events = dayDoc.collection('events');

    await _db.runTransaction((tx) async {
      tx.set(events.doc(), {
        'text': text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.set(
        dayDoc,
        {
          'eventCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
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
        .update({'text': text.trim()});
  }

  Future<void> deleteEvent(DateTime day, String id) async {
    final key = _dayKey(day);
    final dayDoc =
        _db.collection('classes').doc(classId).collection('calendar').doc(key);
    final evRef = dayDoc.collection('events').doc(id);

    await _db.runTransaction((tx) async {
      // önce oku
      final snap = await tx.get(dayDoc);
      final data = snap.data() ?? {};
      final cur = (data['eventCount'] as num?)?.toInt() ?? 0;
      final next = cur > 0 ? cur - 1 : 0;

      // sonra yaz
      tx.delete(evRef);
      tx.set(
        dayDoc,
        {
          'eventCount': next,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }

  // ========================= ÖDEVLER =========================
  Stream<List<Homework>> homeworksStream({bool onlyUpcoming = false}) {
    Query<Map<String, dynamic>> q = _db
        .collection('classes')
        .doc(classId)
        .collection('homeworks')
        .orderBy('dueDate');

    if (onlyUpcoming) {
      q = q.where(
        'dueDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(
          DateTime.now().subtract(const Duration(days: 1)),
        ),
      );
    }

    return q.snapshots().map((snap) => snap.docs.map((d) {
          final data = d.data();

          final ts = data['dueDate'];
          DateTime due = DateTime.now();
          if (ts is Timestamp) {
            due = ts.toDate();
          } else if (ts is String) {
            final parsed = DateTime.tryParse(ts);
            if (parsed != null) due = parsed;
          }

          final createdTs = data['createdAt'];
          final DateTime created =
              (createdTs is Timestamp) ? createdTs.toDate() : DateTime.now();

          final done = (data['isDone'] as bool?) ?? false;

          return Homework(
            id: d.id,
            title: (data['title'] ?? '').toString(),
            description: (data['description'] ?? '').toString(),
            dueDate: due,
            createdAt: created,
            isDone: done,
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
      'isDone': false,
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

  Future<void> setHomeworkDone(String id, bool done) async {
    await _db
        .collection('classes')
        .doc(classId)
        .collection('homeworks')
        .doc(id)
        .set({'isDone': done}, SetOptions(merge: true));
  }

  // ============== VELİ – ÖĞRENCİ BAĞLANTI ==============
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
    final u = userSnap.data() ?? <String, dynamic>{};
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
        ]),
      },
      SetOptions(merge: true),
    );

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
    final data = stuSnap.data();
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
        ]),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  // ----------- VELİLER LİSTESİ (students + users) -----------
  Stream<List<ParentContact>> parentsLinkedStream() {
    final stuRef =
        _db.collection('classes').doc(classId).collection('students');

    return stuRef.snapshots().asyncMap((snap) async {
      final students = snap.docs;

      // 1) parentUid'leri topla
      final uidSet = <String>{};
      for (final d in students) {
        final data = d.data();
        final uid = (data['parentUid'] ?? '').toString().trim();
        if (uid.isNotEmpty) uidSet.add(uid);
      }

      // 2) users koleksiyonundan getir
      final usersMap = <String, Map<String, dynamic>>{};
      if (uidSet.isNotEmpty) {
        final uidList = uidSet.toList();
        const chunk = 10; // whereIn limiti
        for (var i = 0; i < uidList.length; i += chunk) {
          final part = uidList.sublist(
            i,
            i + chunk > uidList.length ? uidList.length : i + chunk,
          );
          final qs = await _db
              .collection('users')
              .where(FieldPath.documentId, whereIn: part)
              .get();
          for (final u in qs.docs) {
            usersMap[u.id] = u.data();
          }
        }
      }

      // 3) ParentContact listesi
      final res = <ParentContact>[];
      for (final d in students) {
        final s = d.data();
        final uid = (s['parentUid'] ?? '').toString();
        final user = usersMap[uid];

        final name = (user?['name'] ?? s['parentName'] ?? '').toString();
        final phone =
            (user?['parentPhone'] ?? user?['phone'] ?? s['parentPhone'] ?? '')
                .toString();
        final email = (user?['email'] ?? s['email'] ?? '').toString();

        if (name.isEmpty && phone.isEmpty && email.isEmpty) continue;

        res.add(
          ParentContact(
            id: uid.isNotEmpty ? uid : 'student-${d.id}',
            name: name.isEmpty ? 'Veli' : name,
            phone: phone,
            email: email.isEmpty ? '' : email,
            studentName: (s['name'] ?? '').toString(),
          ),
        );
      }

      return res;
    });
  }

  // ========================= CHAT =========================
  CollectionReference<Map<String, dynamic>> get _threadsCol =>
      _db.collection('classes').doc(classId).collection('chats');

  DocumentReference<Map<String, dynamic>> _threadRef(String id) =>
      _threadsCol.doc(id);

  CollectionReference<Map<String, dynamic>> _messagesCol(String threadId) =>
      _threadRef(threadId).collection('messages');

  String _dmId(String parentKey) => 'DM_$parentKey';

  Stream<List<ChatThread>> chatThreadsForUserStream(String userKey) {
    return _threadsCol
        .where('participants', arrayContains: userKey)
        .snapshots()
        .map((qs) {
      final list = qs.docs.map((d) {
        final data = d.data();
        final parts = (data['participants'] as List? ?? [])
            .map((e) => e.toString())
            .toSet();
        return ChatThread(
          id: d.id,
          title: (data['title'] ?? '').toString(),
          isGroup: (data['isGroup'] == true),
          participants: parts,
          lastMessageText: (data['lastMessageText'] ?? '').toString(),
          lastMessageAt: (data['lastMessageAt'] as Timestamp?)?.toDate(),
          updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
        );
      }).toList();

      list.sort((a, b) {
        final at = a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });

      return list;
    });
  }

  Stream<List<ChatMessage>> chatMessagesStream(String threadId) {
    return _messagesCol(threadId)
        .orderBy('createdAt')
        .snapshots()
        .map((qs) => qs.docs.map((d) {
              final data = d.data();
              return ChatMessage(
                id: d.id,
                senderKey: (data['senderKey'] ?? '').toString(),
                text: (data['text'] ?? '').toString(),
                createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
              );
            }).toList());
  }

  Future<String> ensureDirectThread({
    required String teacherKey,
    required String parentKey,
    required String title,
  }) async {
    final id = _dmId(parentKey);
    final ref = _threadRef(id);

    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'title': title,
        'isGroup': false,
        'participants': [teacherKey, parentKey],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessageText': '',
        'lastMessageAt': null,
      });
    } else {
      if (title.trim().isNotEmpty) {
        await ref.set({'title': title}, SetOptions(merge: true));
      }
    }
    return id;
  }

  Future<String> createChatGroup({
    required String title,
    required Set<String> participants,
  }) async {
    final ref = await _threadsCol.add({
      'title': title.trim(),
      'isGroup': true,
      'participants': participants.toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastMessageText': '',
      'lastMessageAt': null,
    });
    return ref.id;
  }

  Future<void> sendChatMessage({
    required String threadId,
    required String senderKey,
    required String text,
  }) async {
    final tRef = _threadRef(threadId);
    final mRef = _messagesCol(threadId).doc();

    await _db.runTransaction((tx) async {
      tx.set(mRef, {
        'senderKey': senderKey,
        'text': text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.set(
        tRef,
        {
          'lastMessageText': text.trim(),
          'lastMessageAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }

  Future<void> renameChatThread(String threadId, String newTitle) async {
    await _threadRef(threadId)
        .set({'title': newTitle.trim()}, SetOptions(merge: true));
  }

  Future<void> clearChatMessages(String threadId) async {
    final qs = await _messagesCol(threadId).get();
    final batch = _db.batch();
    for (final d in qs.docs) {
      batch.delete(d.reference);
    }
    batch.set(
      _threadRef(threadId),
      {
        'lastMessageText': '',
        'lastMessageAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Future<void> deleteChatThreadWithMessages(String threadId) async {
    final msgs = await _messagesCol(threadId).get();
    final batch = _db.batch();
    for (final d in msgs.docs) {
      batch.delete(d.reference);
    }
    batch.delete(_threadRef(threadId));
    await batch.commit();
  }
}
