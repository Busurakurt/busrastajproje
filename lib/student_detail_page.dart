import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:stajprojem/student.dart';
import 'package:stajprojem/session.dart';
import 'data/school_data_service.dart';

class AttendanceInfo {
  int attended;
  int total;
  AttendanceInfo({required this.attended, required this.total});
}

class DevelopmentEntry {
  DateTime date;
  String title;
  String note;
  int? score;
  DevelopmentEntry({
    required this.date,
    required this.title,
    required this.note,
    this.score,
  });
}

class DevelopmentStore {
  static final Map<String, List<DevelopmentEntry>> _data = {};
  static List<DevelopmentEntry> forStudent(String id) =>
      _data[id] ??= <DevelopmentEntry>[];
}

class AttendanceLessonsStore {
  static final Map<String, AttendanceInfo> _data = {};
  static AttendanceInfo? get(String id) => _data[id];
  static void set(String id, int attended, int total) {
    if (total < 0) total = 0;
    if (attended < 0) attended = 0;
    if (attended > total) attended = total;
    _data[id] = AttendanceInfo(attended: attended, total: total);
  }
}

class StudentDetailPage extends StatefulWidget {
  const StudentDetailPage({
    super.key,
    required this.student,
    required this.heroTag,
    required this.service, // <-- GEREKLİ
  });

  final Student student;
  final String heroTag;
  final SchoolDataService service; // <-- GEREKLİ

  @override
  State<StudentDetailPage> createState() => _StudentDetailPageState();
}

class _StudentDetailPageState extends State<StudentDetailPage> {
  String _parentName = '';
  String _parentPhone = '';
  String _parentEmail = '';
  late List<DevelopmentEntry> _devs;

  late int _attended;
  late int _total;

  static const _green = Color(0xFF78A76D);
  static const _purple = Color(0xFF7E57C2);
  static const _pageBg = Color(0xFFF6F7FB);

  @override
  void initState() {
    super.initState();
    _parentName = widget.student.parentName;
    _parentPhone = widget.student.parentPhone;
    _parentEmail = widget.student.email;

    _devs = DevelopmentStore.forStudent(widget.student.id);
    if (_devs.isEmpty) {
      _devs.add(DevelopmentEntry(
        date: DateTime.now(),
        title: "Fen dersi performansı",
        note: "Deney raporunu düzgün hazırladı, yönergeleri takip etti.",
        score: 85,
      ));
    }

    final exist = AttendanceLessonsStore.get(widget.student.id);
    if (exist != null) {
      _attended = exist.attended;
      _total = exist.total;
    } else {
      const defTotal = 100;
      _attended = (widget.student.attendancePercent * defTotal).round();
      _total = defTotal;
      AttendanceLessonsStore.set(widget.student.id, _attended, _total);
    }
  }

  Future<void> _editParentContact() async {
    final isTeacher = context.read<Session>().isTeacher;
    if (!isTeacher) return;

    final nameCtrl = TextEditingController(text: _parentName);
    final phoneCtrl = TextEditingController(text: _parentPhone);
    final mailCtrl = TextEditingController(text: _parentEmail);

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Veli Bilgilerini Düzenle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Veli Adı')),
            TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Telefon')),
            TextField(
                controller: mailCtrl,
                decoration: const InputDecoration(labelText: 'E-posta')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Kaydet')),
        ],
      ),
    );

    if (ok == true) {
      try {
        await widget.service.updateStudentParentContactAndAutolink(
          studentId: widget.student.id,
          parentName: nameCtrl.text,
          parentPhone: phoneCtrl.text,
          parentEmail: mailCtrl.text,
        );
        if (!mounted) return;
        setState(() {
          _parentName = nameCtrl.text.trim();
          _parentPhone = phoneCtrl.text.trim();
          _parentEmail = mailCtrl.text.trim();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veli bilgileri güncellendi')),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Güncellenemedi: $e')),
        );
      }
    }
  }

  Future<void> _addOrEditDev({DevelopmentEntry? editing, int? index}) async {
    final res = await showDialog<DevelopmentEntry>(
      context: context,
      builder: (_) => _DevelopmentDialog(entry: editing),
    );
    if (res == null) return;

    setState(() {
      if (editing == null) {
        _devs.add(res);
      } else {
        _devs[index!] = res;
      }
    });
  }

  void _deleteDev(int i) {
    setState(() => _devs.removeAt(i));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Gelişim kaydı silindi.")));
  }

  void _editAttendance() {
    int tmpTotal = _total;
    int tmpAbsent = (_total - _attended).clamp(0, _total);

    final totalCtrl = TextEditingController(text: tmpTotal.toString());
    final absentCtrl = TextEditingController(text: tmpAbsent.toString());

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Devam Durumu (Ders)"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: totalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Toplam Ders")),
            const SizedBox(height: 8),
            TextField(
                controller: absentCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Devamsız Ders")),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Vazgeç")),
          ElevatedButton(
            onPressed: () {
              tmpTotal = int.tryParse(totalCtrl.text) ?? tmpTotal;
              tmpAbsent = int.tryParse(absentCtrl.text) ?? tmpAbsent;
              if (tmpTotal < 0) tmpTotal = 0;
              if (tmpAbsent < 0) tmpAbsent = 0;
              if (tmpAbsent > tmpTotal) tmpAbsent = tmpTotal;
              setState(() {
                _total = tmpTotal;
                _attended = _total - tmpAbsent;
                AttendanceLessonsStore.set(
                    widget.student.id, _attended, _total);
              });
              Navigator.pop(context);
            },
            child: const Text("Kaydet"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = context.watch<Session>().isTeacher;
    final absent = (_total - _attended).clamp(0, _total);
    final percent = _total > 0 ? (100 * _attended / _total) : 0.0;

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _green,
        elevation: 0,
        title: const Text("Öğrenci Detayı",
            style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      floatingActionButton: isTeacher
          ? FloatingActionButton.extended(
              backgroundColor: _purple,
              onPressed: () => _addOrEditDev(),
              icon: const Icon(Icons.add),
              label: const Text("Gelişim Ekle"),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SoftCard(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Hero(
                tag: widget.heroTag,
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: _green.withOpacity(.2),
                  child: Text(
                    widget.student.name.isNotEmpty
                        ? widget.student.name[0]
                        : '?',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              title: Text(widget.student.name,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              subtitle: Text(
                  "${widget.student.className} • No: ${widget.student.studentNo}",
                  style: TextStyle(color: Colors.grey.shade700)),
            ),
          ),
          const SizedBox(height: 12),
          _SoftCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                        color: _green.withOpacity(.15),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.schedule, color: Colors.black87),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Devam Durumu",
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text("$_attended / $_total ders  (Devamsız: $absent)"),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: _total > 0 ? _attended / _total : 0,
                            minHeight: 10,
                            backgroundColor: _green.withOpacity(.15),
                            valueColor:
                                const AlwaysStoppedAnimation<Color>(_green),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text("%${percent.toStringAsFixed(1)} devam",
                            style: TextStyle(color: Colors.grey.shade700)),
                      ],
                    ),
                  ),
                  if (isTeacher)
                    IconButton(
                      tooltip: "Devam/Ders Düzenle",
                      icon: const Icon(Icons.edit),
                      color: _green,
                      onPressed: _editAttendance,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SoftCard(
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.family_restroom),
                    const SizedBox(width: 8),
                    const Text('İletişim & Veli',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    if (context.read<Session>().isTeacher)
                      IconButton(
                        tooltip: 'Veli Bilgilerini Düzenle',
                        icon: const Icon(Icons.edit),
                        onPressed: _editParentContact,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                ListTile(
                  leading: Icon(Icons.email, color: _purple),
                  title: const Text("E-posta"),
                  subtitle: Text(_parentEmail),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: Icon(Icons.person, color: _purple),
                  title: const Text("Veli"),
                  subtitle: Text(_parentName),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: Icon(Icons.call, color: _purple),
                  title: const Text("Veli Telefon"),
                  subtitle: Text(_parentPhone),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy),
                    color: _purple,
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                "Veli telefonu kopyalandı: $_parentPhone")),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SoftCard(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.trending_up, size: 20),
                      SizedBox(width: 8),
                      Text("Öğrenci Gelişimi",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_devs.isEmpty)
                    Text("Henüz gelişim kaydı yok.",
                        style: TextStyle(color: Colors.grey.shade700)),
                  if (_devs.isNotEmpty)
                    ...List.generate(_devs.length, (i) {
                      final d = _devs[i];
                      final dateStr =
                          "${d.date.day.toString().padLeft(2, '0')}.${d.date.month.toString().padLeft(2, '0')}.${d.date.year}";
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _purple.withOpacity(.06),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _purple.withOpacity(.15)),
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
                                          color: _purple.withOpacity(.4)),
                                    ),
                                    child: Text("%${d.score}",
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                  ),
                                if (isTeacher)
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
  double? _score;

  static const _green = Color(0xFF78A76D);
  static const _purple = Color(0xFF7E57C2);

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
          date: _date, title: title, note: note, score: _score?.round()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr =
        "${_date.day.toString().padLeft(2, '0')}.${_date.month.toString().padLeft(2, '0')}.${_date.year}";
    final isEditing = widget.entry != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(isEditing ? "Gelişimi Düzenle" : "Gelişim Ekle",
          style: const TextStyle(fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: "Başlık",
                hintText: "Örn: Fen performansı",
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _purple),
                ),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              decoration: InputDecoration(
                labelText: "Açıklama",
                hintText: "Gözlem ve notlarını yaz",
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _purple),
                ),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 10),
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
            const SizedBox(height: 10),
            Row(
              children: [
                const Text("Puan (opsiyonel)"),
                const SizedBox(width: 12),
                Expanded(
                  child: Slider(
                    value: (_score ?? 80),
                    min: 0,
                    max: 100,
                    divisions: 100,
                    label: ((_score ?? 80).round()).toString(),
                    activeColor: _purple,
                    onChanged: (v) => setState(() => _score = v),
                  ),
                ),
                SizedBox(
                    width: 44,
                    child: Center(child: Text("${(_score ?? 80).round()}"))),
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
          style: ElevatedButton.styleFrom(backgroundColor: _green),
          onPressed: _submit,
          child: Text(isEditing ? "Kaydet" : "Ekle"),
        ),
      ],
    );
  }
}

class _SoftCard extends StatelessWidget {
  const _SoftCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 8))
        ],
      ),
      child: child,
    );
  }
}
