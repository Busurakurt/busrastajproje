// lib/chat_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:stajprojem/session.dart';
import 'package:stajprojem/student.dart';
import 'data/school_data_service.dart';

const Color _kGreen = Color(0xFF78A76D);
const Color _kPurple = Color(0xFF7E57C2);
const Color _kPageBg = Color(0xFFF6F7FB);

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.service, this.students});
  final SchoolDataService service; // AppShell'den geliyor
  final List<Student>? students; // Eski demo verisi kalabilir (opsiyonel)

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  late bool _isTeacher;
  late String _currentUserKey; // "TEACHER" | "PARENT:<telefon>"

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);

    final s = context.read<Session>();
    _isTeacher = s.isTeacher;
    final phone = (s.parentPhone ?? "UNKNOWN").trim();
    _currentUserKey = _isTeacher ? "TEACHER" : "PARENT:$phone";
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Velileri Firestore'dan dinliyoruz
    return StreamBuilder<List<ParentContact>>(
      stream: widget.service.parentsLinkedStream(),
      builder: (context, parentsSnap) {
        final guardians = (parentsSnap.data ?? const <ParentContact>[]).toList()
          ..sort((a, b) => (a.name).compareTo(b.name));

        // Eski students listesinden de guardian türetmek istersen (opsiyonel fallback)
        if (guardians.isEmpty && (widget.students?.isNotEmpty ?? false)) {
          guardians.addAll(_guardiansFromStudents(widget.students!));
        }

        // Katılımcı etiketleri
        final Map<String, String> participantLabels = {
          "TEACHER": "Öğretmen",
          for (final g in guardians)
            "PARENT:${_parentKey(g)}":
                "Veli • ${g.name}${g.studentName != null && g.studentName!.isNotEmpty ? " (${g.studentName})" : ""}",
        };

        final myThreads = _ChatStore.forUser(_currentUserKey);

        return Scaffold(
          backgroundColor: _kPageBg,
          appBar: AppBar(
            backgroundColor: _kGreen,
            elevation: 0,
            leading: const BackButton(color: Colors.white),
            title: const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Sohbet",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            centerTitle: false,
            bottom: TabBar(
              controller: _tab,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              tabs: const [
                Tab(text: "Sohbetler"),
                Tab(text: "Veliler"),
              ],
            ),
            actions: [
              if (_isTeacher)
                IconButton(
                  tooltip: "Grup Oluştur",
                  icon: const Icon(Icons.group_add, color: Colors.white),
                  onPressed: () async {
                    final created = await showDialog<_Thread>(
                      context: context,
                      barrierDismissible: true,
                      builder: (_) => _CreateGroupDialog(guardians: guardians),
                    );
                    if (created != null && mounted) {
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Grup oluşturuldu.")),
                      );
                    }
                  },
                ),
            ],
          ),
          body: TabBarView(
            controller: _tab,
            children: [
              // --- Sohbetler ---
              myThreads.isEmpty
                  ? const _EmptyState(
                      icon: Icons.forum_outlined,
                      title: "Henüz sohbet yok",
                      subtitle:
                          "Grup oluşturun ya da bir veliyle konuşmaya başlayın.",
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: myThreads.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final t = myThreads[i];
                        final String last = t.messages.isNotEmpty
                            ? (t.messages.last.text ?? "")
                            : "Mesaj yok";
                        return _SoftCard(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _ChatRoomPage(
                                  threadId: t.id,
                                  title: t.title,
                                  currentUserKey: _currentUserKey,
                                  participantLabels: participantLabels,
                                ),
                              ),
                            );
                            setState(() {}); // geri dönünce tazele
                          },
                          child: ListTile(
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _kGreen.withOpacity(.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                  t.isGroup ? Icons.groups : Icons.person,
                                  color: _kGreen),
                            ),
                            title: Text(t.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text(last,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            trailing: const Icon(Icons.arrow_forward_ios,
                                size: 18, color: Colors.grey),
                          ),
                        );
                      },
                    ),

              // --- Veliler (Firestore) ---
              if (parentsSnap.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator())
              else if (guardians.isEmpty)
                Center(
                  child: Text(
                    "Bağlı veli bulunamadı.",
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                )
              else
                ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  itemCount: guardians.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final g = guardians[i];
                    final parentKey = "PARENT:${_parentKey(g)}";
                    final title = g.name.isEmpty
                        ? (g.studentName?.isNotEmpty == true
                            ? "Veli • ${g.studentName}"
                            : "Veli")
                        : "${g.name}${g.studentName != null && g.studentName!.isNotEmpty ? " • ${g.studentName}" : ""}";

                    return _SoftCard(
                      onTap: () async {
                        final dm = _ChatStore.ensureDirect(
                          "TEACHER",
                          parentKey,
                          title,
                        );
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _ChatRoomPage(
                              threadId: dm.id,
                              title: dm.title,
                              currentUserKey: _currentUserKey,
                              participantLabels: participantLabels,
                            ),
                          ),
                        );
                        setState(() {});
                      },
                      child: ListTile(
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _kPurple.withOpacity(.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.family_restroom,
                              color: _kPurple),
                        ),
                        title: Text(
                          g.name.isEmpty ? "İsimsiz Veli" : g.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text([
                          if ((g.studentName ?? "").isNotEmpty) g.studentName!,
                          if (g.phone.isNotEmpty) g.phone,
                          if (g.email.isNotEmpty) g.email,
                        ].join(" • ")),
                        trailing: const Icon(Icons.arrow_forward_ios,
                            size: 18, color: Colors.grey),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

/* ========================= Grup Oluştur Dialog ========================= */

class _CreateGroupDialog extends StatefulWidget {
  const _CreateGroupDialog({required this.guardians});
  final List<ParentContact> guardians;

  @override
  State<_CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<_CreateGroupDialog> {
  final TextEditingController _titleCtrl = TextEditingController();
  final Set<String> _selectedKeys = <String>{}; // PARENT:<key>

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Grup Oluştur"),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: "Grup adı",
                  hintText: "Örn: 4/A Veli Grubu",
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text("Veliler",
                    style: TextStyle(color: Colors.grey.shade700)),
              ),
              const SizedBox(height: 6),
              ...widget.guardians.map((g) {
                final key = "PARENT:${_parentKey(g)}";
                final sub = [
                  if ((g.studentName ?? "").isNotEmpty) g.studentName!,
                  if (g.phone.isNotEmpty) g.phone,
                ].join(" • ");
                return CheckboxListTile(
                  value: _selectedKeys.contains(key),
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selectedKeys.add(key);
                      } else {
                        _selectedKeys.remove(key);
                      }
                    });
                  },
                  title: Text(g.name.isEmpty ? "İsimsiz Veli" : g.name),
                  subtitle: Text(sub),
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Vazgeç")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: _kGreen),
          onPressed: () {
            final title = _titleCtrl.text.trim();
            final parentCount = _selectedKeys.length;

            String? error;
            if (title.isEmpty && parentCount < 2) {
              error = "Lütfen grup adını girin ve en az iki veli seçin.";
            } else if (title.isEmpty) {
              error = "Lütfen grup adını girin.";
            } else if (parentCount < 2) {
              error = "Lütfen en az iki veli seçin.";
            }

            if (error != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(error)));
              return;
            }

            final participants = <String>{"TEACHER", ..._selectedKeys};
            final t = _ChatStore.createGroup(
                title: title, participants: participants);
            Navigator.pop(context, t);
          },
          child: const Text("Oluştur"),
        ),
      ],
    );
  }
}

/* ========================= Sohbet Odası ========================= */

class _ChatRoomPage extends StatefulWidget {
  const _ChatRoomPage({
    required this.threadId,
    required this.title,
    required this.currentUserKey,
    required this.participantLabels,
  });

  final String threadId;
  final String title;
  final String currentUserKey;
  final Map<String, String> participantLabels;

  @override
  State<_ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<_ChatRoomPage> {
  final TextEditingController _msgCtrl = TextEditingController();

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  void _send() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _ChatStore.sendMessage(
      widget.threadId,
      _Message(senderKey: widget.currentUserKey, text: text),
    );
    _msgCtrl.clear();
    setState(() {});
  }

  Future<void> _showThreadInfo() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _ThreadInfoPage(
          threadId: widget.threadId,
          participantLabels: widget.participantLabels,
        ),
      ),
    );
    if (changed == true && mounted) {
      final nt = _ChatStore._threads[widget.threadId];
      if (nt == null) {
        Navigator.pop(context);
      } else {
        setState(() {});
      }
    }
  }

  Future<void> _clearThisChat() async {
    final t = _ChatStore._threads[widget.threadId];
    if (t == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Sohbeti Temizle"),
        content: const Text("Bu odadaki tüm mesajlar silinsin mi?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Vazgeç")),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Sil")),
        ],
      ),
    );

    if (ok == true) {
      setState(() {
        t.messages.clear(); // sadece bu odanın mesajları
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Sohbet temizlendi")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _ChatStore._threads[widget.threadId]!;
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kGreen,
        title:
            Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: "Sohbeti Temizle",
            icon: const Icon(Icons.delete_sweep, color: Colors.white),
            onPressed: _clearThisChat,
          ),
          IconButton(
            tooltip: "Sohbet Detayı",
            icon: const Icon(Icons.info_outline, color: Colors.white),
            onPressed: _showThreadInfo,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              reverse: true,
              itemCount: t.messages.length,
              itemBuilder: (_, idx) {
                final m = t.messages[t.messages.length - 1 - idx];
                final isMine = m.senderKey == widget.currentUserKey;
                return Align(
                  alignment:
                      isMine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    constraints: const BoxConstraints(maxWidth: 280),
                    decoration: BoxDecoration(
                      color: isMine ? _kGreen : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 12,
                            offset: Offset(0, 6)),
                      ],
                    ),
                    child: Text(
                      m.text ?? "",
                      style: TextStyle(
                          color: isMine ? Colors.white : Colors.black87),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                boxShadow: [
                  BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 12,
                      offset: Offset(0, -4))
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      decoration: InputDecoration(
                        hintText: "Mesaj yaz...",
                        filled: true,
                        fillColor: _kPageBg,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _kGreen,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _send,
                    child: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* ========================= Grup Detayı ========================= */

class _ThreadInfoPage extends StatefulWidget {
  const _ThreadInfoPage({
    required this.threadId,
    required this.participantLabels,
  });

  final String threadId;
  final Map<String, String> participantLabels;

  @override
  State<_ThreadInfoPage> createState() => _ThreadInfoPageState();
}

class _ThreadInfoPageState extends State<_ThreadInfoPage> {
  Future<void> _rename() async {
    final t = _ChatStore._threads[widget.threadId];
    if (t == null || !t.isGroup) return;
    final ctrl = TextEditingController(text: t.title);

    final String? newName = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Grup Adını Düzenle"),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
              labelText: "Grup adı", hintText: "Örn: 4/A Veli Grubu"),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: const Text("Vazgeç")),
          ElevatedButton(
            onPressed: () {
              final name = ctrl.text.trim();
              Navigator.of(dialogContext).pop(name.isEmpty ? null : name);
            },
            child: const Text("Kaydet"),
          ),
        ],
      ),
    );

    ctrl.dispose();
    if (newName == null) return;
    _ChatStore.rename(widget.threadId, newName);

    if (!mounted) return;
    setState(() {});
    Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final isTeacher = context.read<Session>().isTeacher;
    final t = _ChatStore._threads[widget.threadId];
    if (!isTeacher || t == null || !t.isGroup) return;

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Grubu Sil"),
        content: const Text("Bu sohbeti silmek istediğine emin misin?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text("Vazgeç")),
          ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text("Sil")),
        ],
      ),
    );

    if (ok != true) return;
    _ChatStore.delete(widget.threadId);

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = context.watch<Session>().isTeacher;
    final t = _ChatStore._threads[widget.threadId];
    if (t == null) {
      return Scaffold(
        appBar: AppBar(
            backgroundColor: _kGreen, title: const Text("Sohbet Detayı")),
        body: const Center(child: Text("Sohbet bulunamadı.")),
      );
    }

    final participants = t.participants.toList()..sort();

    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kGreen,
        title: const Text("Sohbet Detayı"),
        actions: [
          if (isTeacher && t.isGroup) ...[
            IconButton(
                tooltip: "Adı Düzenle",
                icon: const Icon(Icons.edit),
                onPressed: _rename),
            IconButton(
                tooltip: "Grubu Sil",
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _SoftCard(
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _kGreen.withOpacity(.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(t.isGroup ? Icons.groups : Icons.person,
                    color: _kGreen),
              ),
              title: Text(t.title,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(t.isGroup ? "Grup sohbeti" : "Birebir sohbet"),
            ),
          ),
          const SizedBox(height: 16),
          const Text("Katılımcılar",
              style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...participants.map((key) {
            final isT = key == "TEACHER";
            final label = widget.participantLabels[key] ??
                (isT ? "Öğretmen" : key.replaceFirst("PARENT:", "Veli • "));
            return Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (isT ? _kGreen : _kPurple).withOpacity(.12),
                  child: Icon(isT ? Icons.school : Icons.family_restroom,
                      color: isT ? _kGreen : _kPurple),
                ),
                title: Text(label),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

/* ========================= In-memory Store ve Modeller ========================= */

class _Message {
  final String senderKey; // "TEACHER" | "PARENT:<telefon veya id>"
  final String? text;
  final DateTime time;
  _Message({required this.senderKey, this.text, DateTime? time})
      : time = time ?? DateTime.now();
}

class _Thread {
  final String id;
  final String title;
  final bool isGroup;
  final Set<String> participants;
  final List<_Message> messages;
  _Thread({
    required this.id,
    required this.title,
    required this.isGroup,
    required this.participants,
    List<_Message>? messages,
  }) : messages = messages ?? <_Message>[];
}

class _ChatStore {
  static final Map<String, _Thread> _threads = <String, _Thread>{};

  static List<_Thread> forUser(String userKey) {
    final list =
        _threads.values.where((t) => t.participants.contains(userKey)).toList();
    list.sort((a, b) {
      final aTime = a.messages.isNotEmpty
          ? a.messages.last.time
          : DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.messages.isNotEmpty
          ? b.messages.last.time
          : DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return list;
  }

  static _Thread ensureDirect(
      String teacherKey, String parentKey, String title) {
    final id = "DM:$parentKey";
    if (_threads.containsKey(id)) return _threads[id]!;
    final t = _Thread(
        id: id,
        title: title,
        isGroup: false,
        participants: {teacherKey, parentKey});
    _threads[id] = t;
    return t;
  }

  static _Thread createGroup(
      {required String title, required Set<String> participants}) {
    final id = "GRP:${DateTime.now().millisecondsSinceEpoch}";
    final t = _Thread(
        id: id, title: title, isGroup: true, participants: participants);
    _threads[id] = t;
    return t;
  }

  static void sendMessage(String threadId, _Message msg) {
    final t = _threads[threadId];
    if (t == null) return;
    t.messages.add(msg);
  }

  static void rename(String threadId, String newTitle) {
    final t = _threads[threadId];
    if (t == null) return;
    _threads[threadId] = _Thread(
      id: t.id,
      title: newTitle,
      isGroup: t.isGroup,
      participants: t.participants,
      messages: List<_Message>.from(t.messages),
    );
  }

  static void delete(String threadId) {
    _threads.remove(threadId);
  }
}

/* ========================= Yardımcılar ========================= */

// ParentContact -> tekil anahtar (telefon varsa tel, yoksa id)
String _parentKey(ParentContact p) {
  final key = p.phone.trim();
  return key.isNotEmpty
      ? key
      : (p.id.trim().isNotEmpty ? p.id.trim() : "UNKNOWN");
}

// Eski Student listesinden guardian üretmek için opsiyonel fallback
List<ParentContact> _guardiansFromStudents(List<Student> students) {
  final Map<String, ParentContact> map = <String, ParentContact>{};
  for (final s in students) {
    final phone = s.parentPhone.trim();
    if (phone.isEmpty) continue;
    final id = "student-${s.id}";
    map.putIfAbsent(
      phone,
      () => ParentContact(
        id: id,
        name: s.parentName,
        phone: phone,
        email: s.email,
        studentId: s.id,
        studentName: s.name,
      ),
    );
  }
  return map.values.toList();
}

/* ========================= UI Parçaları ========================= */

class _EmptyState extends StatelessWidget {
  const _EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.grey.shade500),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

class _SoftCard extends StatelessWidget {
  const _SoftCard({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0F000000),
                  blurRadius: 16,
                  offset: Offset(0, 8)),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
