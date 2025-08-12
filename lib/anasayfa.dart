import 'package:flutter/material.dart';
import 'package:stajprojem/calender_page.dart';
import 'package:stajprojem/chat_page.dart';
import 'package:stajprojem/profil_page.dart';
import 'package:stajprojem/studentlist_page.dart';
import 'package:flutter/gestures.dart';
import 'package:table_calendar/table_calendar.dart';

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
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  DateTime _dayKey(DateTime d) => DateTime(d.year, d.month, d.day);
  // Örnek etkinlik/duyuru verisi: Tarihe bağlı liste
  final Map<DateTime, List<String>> _events = {
    DateTime(2025, 8, 12): [
      "Perşembe 11:00-12:00 Moleküller dersi",
      "Defter ve kalem getiriniz"
    ],
    DateTime(2025, 8, 15): ["Haftaya deney yapılacak, malzemeleri unutmayın"],
    DateTime(2025, 8, 20): ["Ödev teslimi: Photosynthesis"],
  };

  final List<String> announcements = [
    "Perşembe günü 11:00-12:00 Moleküller dersi.",
    "Ek bilgi: Lütfen defterlerinizi ve kalemlerinizi getirin.",
    "Haftaya deney yapılacaktır. Malzemelerinizi unutmayın.",
    "Unutmayın, ders öncesinde ödevlerinizi teslim etmiş olmanız gerekiyor."
  ];

  // Ödevler listesi
  final List<Map<String, String>> tasks = [
    {"title": "Molecular diagrams", "due": "Due: 10 April"},
    {"title": "Digestive system", "due": "Due: 10 April"},
    {"title": "Photosynthesis", "due": "Due: 15 April"},
    {"title": "Water Cycle", "due": "Due: 20 April"},
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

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
    return Scaffold(
      appBar: AppBar(
        title: const Text("Grade 4A",
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        // Kaydırılabilir hale getirdik
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // DUYURULAR
            const Text("Duyurular",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...announcements.map((announcement) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxHeight: 120, // çok uzun olursa scroll çıksın
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange[100],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: Text(
                        announcement,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
            const SizedBox(height: 20),

            // Ödevler başlığı

            const Text(
              "Assigned Tasks",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            // Yana kaydırılabilen ödev listesi
            SizedBox(
              height: 140,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: tasks.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cardWidth =
                      MediaQuery.of(context).size.width * 0.6; // ekranın %60'ı

                  return SizedBox(
                    width: cardWidth, // << kritik kısım
                    child: Card(
                      color: Colors.orange[50],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              tasks[index]["title"]!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              tasks[index]["due"]!,
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // Öğrenci listesi
            ElevatedButton.icon(
              icon: const Icon(Icons.people),
              label: const Text("Öğrenci Listesine Git"),
              onPressed: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const StudentListPage()));
              },
            ),
            const SizedBox(height: 20),
            // Takvim başlığı + sağda ok
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Takvim",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_forward_ios, size: 18),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CalendarPage(
                          events: _events, //  ZORUNLU ARGÜMANI GÖNDERDİK
                          initialSelectedDay: _selectedDay ?? _focusedDay,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Anasayfa içi takvim — event olan günleri işaretler
            TableCalendar(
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
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.orange,
        onTap: _onItemTapped,
      ),
    );
  }
}
