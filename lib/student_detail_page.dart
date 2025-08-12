import 'package:flutter/material.dart';
import 'package:stajprojem/studentlist_page.dart';

class DevelopmentEntry {
  DateTime date;
  String title;
  String note;
  int? score; // 0–100 opsiyonel

  DevelopmentEntry({
    required this.date,
    required this.title,
    required this.note,
    this.score,
  });
}

// Basit bir runtime store (in-memory)
class DevelopmentStore {
  static final Map<String, List<DevelopmentEntry>> _data = {};

  static List<DevelopmentEntry> forStudent(String studentId) =>
      _data[studentId] ??= <DevelopmentEntry>[];
}

class StudentDetailPage extends StatefulWidget {
  const StudentDetailPage({
    super.key,
    required this.student,
    required this.heroTag,
    required this.isTeacher,
  });

  final Student student;
  final String heroTag;
  final bool isTeacher;

  @override
  State<StudentDetailPage> createState() => _StudentDetailPageState();
}

class _StudentDetailPageState extends State<StudentDetailPage> {
  late List<DevelopmentEntry> _devs;

  @override
  void initState() {
    super.initState();
    _devs = DevelopmentStore.forStudent(widget.student.id);

    // DEMO: ilk girişte boşsa örnek 1 kayıt ekleyelim (istemezsen kaldır)
    if (_devs.isEmpty) {
      _devs.add(
        DevelopmentEntry(
          date: DateTime.now(),
          title: "Fen dersi performansı",
          note: "Deney raporunu düzgün hazırladı, yönergeleri takip etti.",
          score: 85,
        ),
      );
    }
  }

  Future<void> _addOrEditDev({DevelopmentEntry? editing, int? index}) async {
    final result = await showDialog<DevelopmentEntry>(
      context: context,
      builder: (_) => _DevelopmentDialog(entry: editing),
    );
    if (result == null) return;

    setState(() {
      if (editing == null) {
        _devs.add(result);
      } else {
        _devs[index!] = result;
      }
    });
  }

  void _deleteDev(int index) {
    setState(() => _devs.removeAt(index));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Gelişim kaydı silindi.")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attendancePct =
        (widget.student.attendancePercent * 100).toStringAsFixed(0);

    return Scaffold(
      appBar: AppBar(title: const Text("Öğrenci Detayı")),
      floatingActionButton: widget.isTeacher
          ? FloatingActionButton.extended(
              onPressed: () => _addOrEditDev(),
              icon: const Icon(Icons.add),
              label: const Text("Gelişim Ekle"),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Üst kart
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Hero(
                    tag: widget.heroTag,
                    child: CircleAvatar(
                      radius: 34,
                      backgroundColor: Colors.orange.shade100,
                      child: Text(
                        widget.student.name.isNotEmpty
                            ? widget.student.name[0]
                            : "?",
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.student.name,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                            "${widget.student.className}  •  No: ${widget.student.studentNo}",
                            style: TextStyle(color: Colors.grey.shade700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Devam durumu
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Devam Durumu",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: widget.student.attendancePercent,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    Text("%$attendancePct devam",
                        style: TextStyle(color: Colors.grey.shade700)),
                  ]),
            ),
          ),

          const SizedBox(height: 12),

          // İletişim bilgileri
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.email),
                  title: const Text("E-posta"),
                  subtitle: Text(widget.student.email),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text("Veli"),
                  subtitle: Text(widget.student.parentName),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.call),
                  title: const Text("Veli Telefon"),
                  subtitle: Text(widget.student.parentPhone),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Veli telefonu kopyalandı.")),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 🔸 Öğrenci Gelişimi — herkes görür, sadece öğretmen düzenler
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Öğrenci Gelişimi",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (_devs.isEmpty)
                    Text("Henüz gelişim kaydı yok.",
                        style: TextStyle(color: Colors.grey.shade700)),
                  if (_devs.isNotEmpty)
                    ...List.generate(_devs.length, (i) {
                      final d = _devs[i];
                      final dateStr =
                          "${d.date.day.toString().padLeft(2, '0')}.${d.date.month.toString().padLeft(2, '0')}.${d.date.year}";
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            title: Text(d.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(dateStr,
                                    style:
                                        TextStyle(color: Colors.grey.shade700)),
                                const SizedBox(height: 4),
                                Text(d.note),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (d.score != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                          color: Colors.orange.shade200),
                                    ),
                                    child: Text("%${d.score}",
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                  ),
                                if (widget.isTeacher)
                                  PopupMenuButton<String>(
                                    onSelected: (val) {
                                      if (val == "edit") {
                                        _addOrEditDev(editing: d, index: i);
                                      } else if (val == "delete") {
                                        _deleteDev(i);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                          value: "edit",
                                          child: Text("Düzenle")),
                                      PopupMenuItem(
                                          value: "delete", child: Text("Sil")),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Hızlı işlemler (örnek)
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Notlar sayfası yakında.")),
                    );
                  },
                  icon: const Icon(Icons.grade),
                  label: const Text("Notlar"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Mesajlaşma yakında.")),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text("Veliye Mesaj"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DevelopmentDialog extends StatefulWidget {
  const _DevelopmentDialog({this.entry});
  final DevelopmentEntry? entry;

  @override
  State<_DevelopmentDialog> createState() => _DevelopmentDialogState();
}

class _DevelopmentDialogState extends State<_DevelopmentDialog> {
  late DateTime _date;
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  double? _score; // 0–100

  @override
  void initState() {
    super.initState();
    _date = widget.entry?.date ?? DateTime.now();
    _titleCtrl.text = widget.entry?.title ?? "";
    _noteCtrl.text = widget.entry?.note ?? "";
    _score = widget.entry?.score?.toDouble();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final res = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
    );
    if (res != null) setState(() => _date = res);
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    final note = _noteCtrl.text.trim();
    if (title.isEmpty || note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Başlık ve açıklama boş olamaz.")),
      );
      return;
    }
    Navigator.pop(
      context,
      DevelopmentEntry(
        date: _date,
        title: title,
        note: note,
        score: _score?.round(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr =
        "${_date.day.toString().padLeft(2, '0')}.${_date.month.toString().padLeft(2, '0')}.${_date.year}";
    final isEditing = widget.entry != null;

    return AlertDialog(
      title: Text(isEditing ? "Gelişimi Düzenle" : "Gelişim Ekle"),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: "Başlık",
                hintText: "Örn: Fen performansı",
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: "Açıklama",
                hintText: "Gözlem ve notlarını yaz",
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text("Tarih: $dateStr"),
                const Spacer(),
                TextButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: const Text("Seç"),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text("Puan (opsiyonel)"),
                const SizedBox(width: 12),
                Expanded(
                  child: Slider(
                    value: (_score ?? 80),
                    min: 0,
                    max: 100,
                    label: ((_score ?? 80).round()).toString(),
                    onChanged: (v) => setState(() => _score = v),
                  ),
                ),
                Container(
                  width: 44,
                  alignment: Alignment.center,
                  child: Text("${(_score ?? 80).round()}"),
                )
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Vazgeç")),
        ElevatedButton(
            onPressed: _submit, child: Text(isEditing ? "Kaydet" : "Ekle")),
      ],
    );
  }
}
