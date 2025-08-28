// lib/data/models.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// --- Duyuru ---------------------------------------------------------------
class Announcement {
  final String id;
  final String text;
  final String createdBy;
  final DateTime createdAt;
  final bool requiresAck;

  Announcement({
    required this.id,
    required this.text,
    required this.createdBy,
    required this.createdAt,
    this.requiresAck = false,
  });

  Map<String, dynamic> toMap() => {
    'text': text,
    'createdBy': createdBy,
    'createdAt': createdAt,
    'requiresAck': requiresAck,
  };

  static Announcement from(String id, Map<String, dynamic> m) => Announcement(
    id: id,
    text: (m['text'] ?? '') as String,
    createdBy: (m['createdBy'] ?? '') as String,
    createdAt: (m['createdAt'] is Timestamp)
        ? (m['createdAt'] as Timestamp).toDate()
        : DateTime.tryParse('${m['createdAt']}') ?? DateTime.now(),
    requiresAck: (m['requiresAck'] ?? false) as bool,
  );
}

/// --- Ödev -----------------------------------------------------------------
class Homework {
  final String id;
  final String title;
  final String description;
  final DateTime? dueDate;
  final DateTime? createdAt;
  final bool isDone;

  Homework({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.createdAt,
    this.isDone = false,
  });
}

/// --- Genel Etkinlik (opsiyonel, başka yerde kullanıyorsan) ----------------
class EventItem {
  final String id;
  final String title;
  final String kind; // exam | meeting | activity
  final DateTime date;

  EventItem({
    required this.id,
    required this.title,
    required this.kind,
    required this.date,
  });
}

/// --- Takvim Günlük Etkinlik ----------------------------------------------
class CalendarEvent {
  final String id;
  final String text; // başlık/metin

  CalendarEvent({
    required this.id,
    required this.text,
  });
}

/// --- Veli -----------------------------------------------------------------
class ParentContact {
  final String id;
  final String name;
  final String phone;
  final String email;       // isteğe bağlı olsun diye default '' veriyoruz
  final String? studentId;
  final String? studentName;

  ParentContact({
    required this.id,
    required this.name,
    required this.phone,
    this.email = '',
    this.studentId,
    this.studentName,
  });
}

/// --- Chat modelleri -------------------------------------------------------
class ChatThread {
  final String id;
  final String title;
  final bool isGroup;
  final Set<String> participants;
  final String? lastMessageText;
  final DateTime? lastMessageAt;
  final DateTime? updatedAt;

  ChatThread({
    required this.id,
    required this.title,
    required this.isGroup,
    required this.participants,
    this.lastMessageText,
    this.lastMessageAt,
    this.updatedAt,
  });
}

class ChatMessage {
  final String id;
  final String senderKey; // "TEACHER" | "PARENT:<key>"
  final String text;
  final DateTime? createdAt;

  ChatMessage({
    required this.id,
    required this.senderKey,
    required this.text,
    this.createdAt,
  });
}
