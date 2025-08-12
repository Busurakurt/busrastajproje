import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarPage extends StatefulWidget {
  final Map<DateTime, List<String>> events;
  final DateTime? initialSelectedDay;

  const CalendarPage({
    super.key,
    required this.events,
    this.initialSelectedDay,
  });

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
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

  @override
  Widget build(BuildContext context) {
    final eventsToday = _getEventsForDay(_selectedDay ?? _focusedDay);

    return Scaffold(
      appBar: AppBar(title: const Text("Takvim Detayı")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TableCalendar(
              focusedDay: _focusedDay,
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              calendarFormat: CalendarFormat.month,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              eventLoader: (day) => _getEventsForDay(day),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, day, events) {
                  if (events.isEmpty) return const SizedBox.shrink();
                  return Positioned(
                    bottom: 4,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.orange,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const Divider(height: 0),
          Expanded(
            child: eventsToday.isEmpty
                ? const Center(child: Text("Bu gün için bir bildirim yok."))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: eventsToday.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.notifications),
                        title: Text(eventsToday[i]),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
