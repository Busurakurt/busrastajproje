/*import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:stajprojem/chat_page.dart';
import 'package:stajprojem/profil_page.dart';
import 'package:stajprojem/studentlist_page.dart';
import 'package:stajprojem/calender_page.dart';
import 'package:stajprojem/ui/widgets.dart';

class MyScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.unknown,
      };
}

class Anasayfa extends StatefulWidget {
  const Anasayfa({super.key});

  @override
  _AnasayfaState createState() => _AnasayfaState();
}

class _AnasayfaState extends State<Anasayfa> {
  int _selectedIndex = 1;
  final bool isTeacher = true; // DEMO

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

  final Map<DateTime, List<String>> _events = {
    DateTime(2025, 8, 12): [
      "Perşembe 11:00-12:00 Moleküller dersi",
      "Defter ve kalem getiriniz"
    ],
    DateTime(2025, 8, 15): ["Haftaya deney yapılacak, malzemeleri unutmayın"],
    DateTime(2025, 8, 20): ["Ödev teslimi: Photosynthesis"],
  };

  final List<String> announcements = const [
    "Perşembe günü 11:00-12:00 Moleküller dersi.",
    "Ek bilgi: Lütfen defterlerinizi ve kalemlerinizi getirin.",
    "Haftaya deney yapılacaktır. Malzemelerinizi unutmayın.",
    "Unutmayın, ders öncesinde ödevlerinizi teslim etmiş olmanız gerekiyor."
  ];

  final List<Map<String, String>> tasks = const [
    {"title": "Molecular diagrams", "due": "Due: 10 April"},
    {"title": "Digestive system", "due": "Due: 10 April"},
    {"title": "Photosynthesis", "due": "Due: 15 April"},
    {"title": "Water Cycle", "due": "Due: 20 April"},
  ];

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
    if (index == 0) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const ChatPage()));
    } else if (index == 2) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const ProfilePage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // HERO — üç nokta YOK, geri butonu YOK
            HeaderHeroCard(
              title: "Grade 4A",
              subtitle: "Bilim • Fen • Deney",
              backgroundColor: const Color(0xFF78A76D),
              leadingAvatar: Container(
                width: 56,
                height: 56,
                color: Colors.orange.shade300,
                child: const Icon(Icons.school, size: 36, color: Colors.white),
              ),
              stats: const [
                StatPill(icon: Icons.group, text: "28 Öğrenci"),
                StatPill(icon: Icons.star, text: "5.0 Puan"),
              ],
              showBack: false,
              showDots: false,
            ),
            const SizedBox(height: 24),

            // DUYURULAR
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text("Duyurular",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ...announcements.map(
              (a) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x0F000000),
                          blurRadius: 16,
                          offset: Offset(0, 8))
                    ],
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.campaign, color: Colors.green.shade700),
                    ),
                    title: Text(a.split(".").first,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(a),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // ASSIGNED TASKS — YATAY KAYDIRILABİLİR
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text("Assigned Tasks",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                itemCount: tasks.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final t = tasks[i];
                  final cardW = width * 0.68;
                  return SizedBox(
                    width: cardW,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 16,
                              offset: Offset(0, 8))
                        ],
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(Icons.menu_book,
                                    color: Colors.green.shade700),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  t["title"]!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(t["due"]!,
                              style: TextStyle(color: Colors.grey.shade700)),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (t["title"]!.length % 10) / 10.0,
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 18),

            // ÖĞRENCİ LİSTESİ BUTONU
            SizedBox(
              height: 56,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.people_alt_outlined),
                label: const Text("Öğrenci Listesine Git"),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const StudentListPage()),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // TAKVİM BAŞLIK + SAĞDA OK (3 nokta YOK)
            Row(
              children: [
                const Text("Takvim",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.arrow_forward_ios, size: 18),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CalendarPage(
                          events: _events,
                          initialSelectedDay: _selectedDay ?? _focusedDay,
                          isTeacher: isTeacher,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),

            // TAKVİM — daha şık görünüm
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(12),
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
                  eventLoader: (day) => _events[_dayKey(day)] ?? const [],
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 18),
                    leftChevronIcon: const Icon(Icons.chevron_left, size: 24),
                    rightChevronIcon: const Icon(Icons.chevron_right, size: 24),
                  ),
                  daysOfWeekStyle: const DaysOfWeekStyle(
                    weekdayStyle: TextStyle(fontWeight: FontWeight.w600),
                    weekendStyle: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  calendarStyle: CalendarStyle(
                    todayDecoration: BoxDecoration(
                      color: Colors.orange.withOpacity(.15),
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: const BoxDecoration(
                      color: Colors.orange,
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
                    markerBuilder: (context, day, events) {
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
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 1),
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
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.orange,
        onTap: _onItemTapped,
      ),
    );
  }
}*/
