import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarPage extends StatefulWidget {
  final Map<DateTime, List<String>> events; // in-memory referans
  final DateTime? initialSelectedDay;
  final bool isTeacher;

  const CalendarPage({
    super.key,
    required this.events,
    this.initialSelectedDay,
    required this.isTeacher,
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

  List<String> _getEventsForDay(DateTime day) {
    return widget.events[_dayKey(day)] ?? const [];
  }

  Future<void> _addOrEditEvent({int? index}) async {
    final day = _dayKey(_selectedDay ?? _focusedDay);
    final isEditing = index != null;
    final controller = TextEditingController(
      text: isEditing ? _getEventsForDay(day)[index!] : "",
    );

    final String? result = await showDialog<String>(
      context: context,
      barrierDismissible: true, // dışarı tıklayınca kapanır
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isEditing ? "Etkinliği Düzenle" : "Etkinlik Ekle"),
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
            onPressed: () => Navigator.of(dialogContext).pop(null), // Vazgeç
            child: const Text("Vazgeç"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kGreen),
            onPressed: () {
              final text = controller.text.trim();
              Navigator.of(dialogContext).pop(text.isEmpty ? null : text);
            },
            child: Text(isEditing ? "Kaydet" : "Ekle"),
          ),
        ],
      ),
    );

    controller.dispose(); // dialog kapandıktan sonra controller'ı serbest bırak

    if (result == null || result.isEmpty) return;

    setState(() {
      final list = widget.events[day] ??= <String>[];
      if (isEditing) {
        list[index!] = result;
      } else {
        list.add(result);
      }
    });
  }

  void _deleteEvent(int index) {
    final day = _dayKey(_selectedDay ?? _focusedDay);
    setState(() {
      final list = widget.events[day];
      if (list == null) return;
      list.removeAt(index);
      if (list.isEmpty) widget.events.remove(day);
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Etkinlik silindi.")));
  }

  @override
  Widget build(BuildContext context) {
    final day = _dayKey(_selectedDay ?? _focusedDay);
    final eventsToday = _getEventsForDay(day);
    final dateStr =
        "${day.day.toString().padLeft(2, '0')}.${day.month.toString().padLeft(2, '0')}.${day.year}";

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kGreen,
        elevation: 4,
        centerTitle: false, // başlık sola yaslı
        title: const Text(
          "Takvim Detayı",
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          if (widget.isTeacher)
            IconButton(
              icon: const Icon(Icons.add_circle_outline, color: Colors.white),
              tooltip: "Yeni Etkinlik",
              onPressed: () => _addOrEditEvent(),
            ),
        ],
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TableCalendar(
              focusedDay: _focusedDay,
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              calendarFormat: CalendarFormat.month,
              selectedDayPredicate: (d) => isSameDay(_selectedDay, d),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              eventLoader: _getEventsForDay,
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                leftChevronIcon: const Icon(Icons.chevron_left),
                rightChevronIcon: const Icon(Icons.chevron_right),
              ),
              daysOfWeekStyle: const DaysOfWeekStyle(
                weekdayStyle: TextStyle(fontWeight: FontWeight.w600),
                weekendStyle: TextStyle(fontWeight: FontWeight.w600),
              ),
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: kGreen.withOpacity(.25),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: const BoxDecoration(
                  color: kGreen,
                  shape: BoxShape.circle,
                ),
                markerDecoration: const BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                ),
                markersMaxCount: 3,
                outsideDaysVisible: false,
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, _day, events) {
                  if (events.isEmpty) return const SizedBox.shrink();
                  return Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          events.length.clamp(0, 3),
                          (i) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.orange,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const Divider(height: 0),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Text("Seçili Gün: $dateStr",
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Expanded(
            child: eventsToday.isEmpty
                ? const Center(child: Text("Bu gün için etkinlik yok."))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: eventsToday.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final text = eventsToday[i];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.event_note, color: kGreen),
                          title: Text(text),
                          subtitle: Text(dateStr),
                          trailing: widget.isTeacher
                              ? PopupMenuButton<String>(
                                  onSelected: (val) {
                                    if (val == "edit") {
                                      _addOrEditEvent(index: i);
                                    } else if (val == "delete") {
                                      _deleteEvent(i);
                                    }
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
                  ),
          ),
        ],
      ),
    );
  }
}
