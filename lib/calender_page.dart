// lib/calender_page.dart
import 'package:flutter/material.dart';
import 'package:stajprojem/data/models.dart';
import 'package:table_calendar/table_calendar.dart';
import 'data/school_data_service.dart';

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

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime get _monthStart => DateTime(_focusedDay.year, _focusedDay.month, 1);
  DateTime get _monthEnd =>
      DateTime(_focusedDay.year, _focusedDay.month + 1, 0);

  @override
  void initState() {
    super.initState();
    _focusedDay = widget.initialSelectedDay ?? DateTime.now();
    _selectedDay = widget.initialSelectedDay ?? DateTime.now();
  }

  Future<void> _addOrEdit({String? id, String initial = ""}) async {
    final controller = TextEditingController(text: initial);

    String? text;
    try {
      text = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(id == null ? "Etkinlik Ekle" : "Etkinliği Düzenle"),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: "Açıklama",
              hintText: "Örn: 11:00-12:00 Moleküller dersi",
            ),
            autofocus: true,
            maxLines: 2,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              final t = controller.text.trim();
              if (t.isNotEmpty) Navigator.of(ctx).pop(t);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text("Vazgeç"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: kGreen),
              onPressed: () {
                final t = controller.text.trim();
                if (t.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Metin boş olamaz.")),
                  );
                  return;
                }
                Navigator.of(ctx).pop(t);
              },
              child: const Text("Kaydet"),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }

    if (text == null) return;

    final day = _dayOnly(_selectedDay ?? _focusedDay);
    try {
      if (id == null) {
        await widget.service.addEvent(day, text);
      } else {
        await widget.service.editEvent(day, id, text);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(id == null ? "Etkinlik eklendi" : "Etkinlik güncellendi")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Kaydedilemedi: $e")),
      );
    }
  }

  Future<void> _delete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Silinsin mi?"),
        content: const Text("Bu etkinlik kalıcı olarak silinecek."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text("Vazgeç"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text("Sil"),
          ),
        ],
      ),
    );

    if (ok == true) {
      final day = _dayOnly(_selectedDay ?? _focusedDay);
      await widget.service.deleteEvent(day, id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Etkinlik silindi.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = _dayOnly(_selectedDay ?? _focusedDay);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kGreen,
        elevation: 4,
        title:
            const Text("Takvim Detayı", style: TextStyle(color: Colors.white)),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
        actions: [
          IconButton(
            tooltip: "Etkinlik Ekle",
            icon: const Icon(Icons.add_circle_outline, color: Colors.white),
            onPressed: () => _addOrEdit(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: StreamBuilder<Set<DateTime>>(
              stream:
                  widget.service.eventDaysInRangeStream(_monthStart, _monthEnd),
              builder: (context, snap) {
                final daysWithEvents = snap.data ?? const <DateTime>{};
                List _eventLoader(DateTime d) {
                  final only = _dayOnly(d);
                  return daysWithEvents.contains(only) ? const [1] : const [];
                }

                return TableCalendar(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  calendarFormat: CalendarFormat.month,
                  selectedDayPredicate: (d) => isSameDay(_selectedDay, d),
                  onDaySelected: (sel, foc) {
                    setState(() {
                      _selectedDay = sel;
                      _focusedDay = foc;
                    });
                  },
                  onPageChanged: (foc) {
                    setState(() => _focusedDay = foc);
                  },
                  eventLoader: _eventLoader,
                  headerStyle: const HeaderStyle(
                    titleCentered: true,
                    formatButtonVisible: false,
                  ),
                  calendarStyle: const CalendarStyle(
                    markerDecoration: BoxDecoration(
                      color: Color(0xFF7E57C2),
                      shape: BoxShape.circle,
                    ),
                    outsideDaysVisible: false,
                  ),
                );
              },
            ),
          ),
          const Divider(height: 12),
          Expanded(
            child: StreamBuilder<List<CalendarEvent>>(
              stream: widget.service.dayEventsStream(day),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data ?? const [];
                if (items.isEmpty) {
                  return const Center(child: Text("Bu gün için etkinlik yok."));
                }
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
