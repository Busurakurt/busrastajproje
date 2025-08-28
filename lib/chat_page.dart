// lib/chat_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:stajprojem/data/models.dart';
import 'package:stajprojem/student.dart';
import 'package:stajprojem/session.dart';
import 'package:stajprojem/data/school_data_service.dart';

const Color _kGreen = Color(0xFF78A76D);
const Color _kPurple = Color(0xFF7E57C2);
const Color _kPageBg = Color(0xFFF6F7FB);

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.service,
    this.students,
    this.onBackToHome,
  });

  final SchoolDataService service;
  final List<Student>? students;
  final VoidCallback? onBackToHome;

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
    return StreamBuilder<List<ParentContact>>(
      stream: widget.service.parentsLinkedStream(),
      builder: (context, parentsSnap) {
        final guardians = (parentsSnap.data ?? const <ParentContact>[]).toList()
          ..sort((a, b) => (a.name).compareTo(b.name));

        // Eğer Firestore'da hiç parentUid yoksa ama elimizde öğrenciler varsa,
        // öğrencilerden temel veli listesi türetelim (telefon bazlı).
        if (guardians.isEmpty && (widget.students?.isNotEmpty ?? false)) {
          guardians.addAll(_guardiansFromStudents(widget.students!));
        }

        final Map<String, String> participantLabels = {
          "TEACHER": "Öğretmen",
          for (final g in guardians)
            "PARENT:${_parentKey(g)}":
                "Veli • ${g.name}${(g.studentName?.isNotEmpty ?? false) ? " (${g.studentName})" : ""}",
        };

        return WillPopScope(
          onWillPop: () async {
            final nav = Navigator.of(context);
            if (nav.canPop()) {
              nav.pop();
              return false;
            }
            // kök sayfadaysak Anasayfa sekmesine dön
            widget.onBackToHome?.call();
            return false;
          },
          child: Scaffold(
            backgroundColor: _kPageBg,
            appBar: AppBar(
              backgroundColor: _kGreen,
              elevation: 0,
              centerTitle: true,
              title: const Text(
                "Sohbet",
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  final nav = Navigator.of(context);
                  if (nav.canPop()) {
                    nav.pop();
                  } else {
                    widget.onBackToHome?.call();
                  }
                },
              ),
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
                      final threadId = await showDialog<String>(
                        context: context,
                        barrierDismissible: true,
                        builder: (_) => _CreateGroupDialog(
                          guardians: guardians,
                          service: widget.service,
                        ),
                      );
                      if (threadId != null && mounted) {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _ChatRoomPage(
                              service: widget.service,
                              threadId: threadId,
                              currentUserKey: _currentUserKey,
                              participantLabels: participantLabels,
                            ),
                          ),
                        );
                      }
                    },
                  ),
              ],
            ),
            body: TabBarView(
              controller: _tab,
              children: [
                // ====== Sohbetler ======
                StreamBuilder<List<ChatThread>>(
                  stream:
                      widget.service.chatThreadsForUserStream(_currentUserKey),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final threads = snap.data ?? const <ChatThread>[];
                    if (threads.isEmpty) {
                      return const _EmptyState(
                        icon: Icons.forum_outlined,
                        title: "Henüz sohbet yok",
                        subtitle:
                            "Grup oluşturun ya da bir veliyle konuşmaya başlayın.",
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      itemCount: threads.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final t = threads[i];
                        final last = (t.lastMessageText ?? "").isEmpty
                            ? "Mesaj yok"
                            : t.lastMessageText!;
                        return _SoftCard(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _ChatRoomPage(
                                  service: widget.service,
                                  threadId: t.id,
                                  currentUserKey: _currentUserKey,
                                  participantLabels: participantLabels,
                                  initialTitle: t.title,
                                ),
                              ),
                            );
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
                                color: _kGreen,
                              ),
                            ),
                            title: Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              last,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios,
                                size: 18, color: Colors.grey),
                          ),
                        );
                      },
                    );
                  },
                ),

                // ====== Veliler ======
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
                          ? ((g.studentName?.isNotEmpty ?? false)
                              ? "Veli • ${g.studentName}"
                              : "Veli")
                          : "${g.name}${(g.studentName?.isNotEmpty ?? false) ? " • ${g.studentName}" : ""}";

                      return _SoftCard(
                        onTap: () async {
                          final threadId =
                              await widget.service.ensureDirectThread(
                            teacherKey: "TEACHER",
                            parentKey: parentKey,
                            title: title,
                          );
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _ChatRoomPage(
                                service: widget.service,
                                threadId: threadId,
                                currentUserKey: _currentUserKey,
                                participantLabels: participantLabels,
                                initialTitle: title,
                              ),
                            ),
                          );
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
                            if ((g.studentName ?? "").isNotEmpty)
                              g.studentName!,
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
          ),
        );
      },
    );
  }
}

/* ========================= Grup Oluştur Dialog ========================= */

class _CreateGroupDialog extends StatefulWidget {
  const _CreateGroupDialog({required this.guardians, required this.service});
  final List<ParentContact> guardians;
  final SchoolDataService service;

  @override
  State<_CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<_CreateGroupDialog> {
  final TextEditingController _titleCtrl = TextEditingController();
  final Set<String> _selectedKeys = <String>{}; // PARENT:<key>
  bool _saving = false;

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
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text("Vazgeç"),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: _kGreen),
          onPressed: _saving
              ? null
              : () async {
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
                    if (mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(error)));
                    }
                    return;
                  }

                  setState(() => _saving = true);
                  try {
                    final participants = <String>{"TEACHER", ..._selectedKeys};
                    final threadId = await widget.service.createChatGroup(
                      title: title,
                      participants: participants,
                    );
                    if (!mounted) return;
                    Navigator.pop(context, threadId);
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Grup oluşturulamadı: $e")),
                    );
                  } finally {
                    if (mounted) setState(() => _saving = false);
                  }
                },
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text("Oluştur"),
        ),
      ],
    );
  }
}

/* ========================= Sohbet Odası ========================= */

class _ChatRoomPage extends StatefulWidget {
  const _ChatRoomPage({
    required this.service,
    required this.threadId,
    required this.currentUserKey,
    required this.participantLabels,
    this.initialTitle,
  });

  final SchoolDataService service;
  final String threadId;
  final String currentUserKey;
  final Map<String, String> participantLabels;
  final String? initialTitle;

  @override
  State<_ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<_ChatRoomPage> {
  final TextEditingController _msgCtrl = TextEditingController();
  String? _title;

  @override
  void initState() {
    super.initState();
    _title = widget.initialTitle ?? "Sohbet";
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    try {
      await widget.service.sendChatMessage(
        threadId: widget.threadId,
        senderKey: widget.currentUserKey,
        text: text,
      );
      _msgCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gönderilemedi: $e")),
      );
    }
  }

  Future<void> _showThreadInfo() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _ThreadInfoPage(
          service: widget.service,
          threadId: widget.threadId,
          participantLabels: widget.participantLabels,
          initialTitle: _title ?? "Sohbet",
        ),
      ),
    );
    if (changed == true && mounted) {
      setState(() {}); // (opsiyonel) başlık/katılımcı tazelemesi
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kGreen,
        centerTitle: true,
        leading: const BackButton(color: Colors.white),
        title: Text(_title ?? "Sohbet",
            style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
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
            child: StreamBuilder<List<ChatMessage>>(
              stream: widget.service.chatMessagesStream(widget.threadId),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snap.data ?? const <ChatMessage>[];
                if (messages.isEmpty) {
                  return const Center(child: Text("Mesaj yok."));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (_, idx) {
                    final m = messages[messages.length - 1 - idx];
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
                              offset: Offset(0, 6),
                            )
                          ],
                        ),
                        child: Text(
                          m.text,
                          style: TextStyle(
                              color: isMine ? Colors.white : Colors.black87),
                        ),
                      ),
                    );
                  },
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
                    offset: Offset(0, -4),
                  )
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
                        borderRadius: BorderRadius.circular(12),
                      ),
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
    required this.service,
    required this.threadId,
    required this.participantLabels,
    required this.initialTitle,
  });

  final SchoolDataService service;
  final String threadId;
  final Map<String, String> participantLabels;
  final String initialTitle;

  @override
  State<_ThreadInfoPage> createState() => _ThreadInfoPageState();
}

class _ThreadInfoPageState extends State<_ThreadInfoPage> {
  Future<void> _rename() async {
    final ctrl = TextEditingController(text: widget.initialTitle);

    final String? newName = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Grup Adını Düzenle"),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: "Grup adı",
            hintText: "Örn: 4/A Veli Grubu",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: const Text("Vazgeç"),
          ),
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
    await widget.service.renameChatThread(widget.threadId, newName);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Future<void> _clearThisChat() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Sohbeti Temizle"),
        content: const Text("Bu odadaki tüm mesajlar silinsin mi?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Vazgeç"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Sil"),
          ),
        ],
      ),
    );

    if (ok == true) {
      await widget.service.clearChatMessages(widget.threadId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Sohbet temizlendi")),
      );
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Grubu Sil"),
        content: const Text("Bu sohbeti silmek istediğine emin misin?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text("Vazgeç"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text("Sil"),
          ),
        ],
      ),
    );

    if (ok != true) return;
    await widget.service.deleteChatThreadWithMessages(widget.threadId);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kGreen,
        centerTitle: true,
        title: const Text("Sohbet Detayı"),
        actions: [
          IconButton(
            tooltip: "Adı Düzenle",
            icon: const Icon(Icons.edit),
            onPressed: _rename,
          ),
          IconButton(
            tooltip: "Sohbeti Temizle",
            icon: const Icon(Icons.delete_sweep),
            onPressed: _clearThisChat,
          ),
          IconButton(
            tooltip: "Grubu Sil",
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text("Katılımcılar",
              style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...widget.participantLabels.entries.map((e) {
            final isT = e.key == "TEACHER";
            return Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: (isT ? _kGreen : _kPurple).withOpacity(.12),
                  child: Icon(
                    isT ? Icons.school : Icons.family_restroom,
                    color: isT ? _kGreen : _kPurple,
                  ),
                ),
                title: Text(e.value),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

/* ========================= Yardımcılar & UI Parçaları ========================= */

String _parentKey(ParentContact p) {
  final key = p.phone.trim();
  return key.isNotEmpty
      ? key
      : (p.id.trim().isNotEmpty ? p.id.trim() : "UNKNOWN");
}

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
        studentId: s.id, // modelinde yoksa bu satırı silebilirsin
        studentName: s.name,
      ),
    );
  }
  return map.values.toList();
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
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
                offset: Offset(0, 8),
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
