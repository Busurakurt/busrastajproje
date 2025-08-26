// lib/pages/calendar_page.dart
import 'package:flutter/material.dart';
import '../data/school_data_service.dart';

class CalendarPage extends StatefulWidget {
  final SchoolDataService service;
  final bool isTeacher;
  final DateTime? initialSelectedDay;

  const CalendarPage({
    super.key,
    required this.service,
    required this.isTeacher,
    this.initialSelectedDay,
  });

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  static const Color kGreen = Color(0xFF78A76D);
  late DateTime _focusedDay;
  DateTime? _selectedDay;

  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _focusedDay = widget.initialSelectedDay ?? DateTime.now();
    _selectedDay = widget.initialSelectedDay ?? DateTime.now();
  }

  Future<void> _addOrEdit({String? id, String initial = ""}) async {
    final controller = TextEditingController(text: initial);
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(id == null ? "Etkinlik Ekle" : "Etkinliği Düzenle"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: "Açıklama",
            hintText: "Örn: 11:00-12:00 Moleküller dersi",
          ),
          autofocus: true,
          maxLines: 2,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Vazgeç")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kGreen),
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(context, text.isEmpty ? null : text);
            },
            child: const Text("Kaydet"),
          ),
        ],
      ),
    );
    controller.dispose();
    if (res == null) return;
    final day = _dayKey(_selectedDay ?? _focusedDay);
    if (id == null) {
      await widget.service.addEvent(day, res);
    } else {
      await widget.service.editEvent(day, id, res);
    }
  }

  Future<void> _delete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Silinsin mi?"),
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
      final day = _dayKey(_selectedDay ?? _focusedDay);
      await widget.service.deleteEvent(day, id);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Etkinlik silindi.")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = _dayKey(_selectedDay ?? _focusedDay);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kGreen,
        elevation: 4,
        title:
            const Text("Takvim Detayı", style: TextStyle(color: Colors.white)),
        actions: [
          if (widget.isTeacher)
            IconButton(
              icon: const Icon(Icons.add_circle_outline, color: Colors.white),
              onPressed: () => _addOrEdit(),
            ),
        ],
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
      ),
      body: Column(
        children: [
          // Üstte sadece gün seçimi (TableCalendar kullanıyorsan ekleyebilirsin; sade tutuyorum)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                    onPressed: () {
                      setState(() =>
                          _selectedDay = day.subtract(const Duration(days: 1)));
                      _focusedDay = _selectedDay!;
                    },
                    icon: const Icon(Icons.chevron_left)),
                Text(
                    '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                IconButton(
                    onPressed: () {
                      setState(() =>
                          _selectedDay = day.add(const Duration(days: 1)));
                      _focusedDay = _selectedDay!;
                    },
                    icon: const Icon(Icons.chevron_right)),
              ],
            ),
          ),
          const Divider(height: 0),

          Expanded(
            child: StreamBuilder<List<CalendarEvent>>(
              stream: widget.service.dayEventsStream(day),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data ?? const [];
                if (items.isEmpty)
                  return const Center(child: Text("Bu gün için etkinlik yok."));
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final ev = items[i];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.event_note, color: kGreen),
                        title: Text(ev.text),
                        trailing: widget.isTeacher
                            ? PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == "edit")
                                    _addOrEdit(id: ev.id, initial: ev.text);
                                  if (v == "delete") _delete(ev.id);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                      value: "edit", child: Text("Düzenle")),
                                  PopupMenuItem(
                                      value: "delete", child: Text("Sil")),
                                ],
                              )
                            : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
