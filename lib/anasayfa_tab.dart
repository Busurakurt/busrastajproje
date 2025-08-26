// lib/anasayfa_tab.dart
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:stajprojem/studentlist_page.dart';
import 'package:stajprojem/ui/widgets.dart';
import 'data/school_data_service.dart';
import 'calender_page.dart';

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

class AnasayfaTab extends StatefulWidget {
  const AnasayfaTab({
    super.key,
    required this.service,
    required this.isTeacher,
  });

  final SchoolDataService service;
  final bool isTeacher;

  @override
  State<AnasayfaTab> createState() => _AnasayfaTabState();
}

class _AnasayfaTabState extends State<AnasayfaTab> {
  final PageController _annPage = PageController();
  int _annIndex = 0;

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void dispose() {
    _annPage.dispose();
    super.dispose();
  }

  String _fmt(DateTime? d) {
    if (d == null) return 'Tarih yok';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd.$mm.${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            HeaderHeroCard(
              title: "Grade ${widget.service.classId}",
              subtitle: "Bilim • Fen • Deney",
              backgroundColor: const Color(0xFF78A76D),
              leadingAvatar: Container(
                width: 56,
                height: 56,
                color: Colors.orange.shade300,
                child: const Icon(Icons.school, size: 36, color: Colors.white),
              ),
              stats: const [StatPill(icon: Icons.group, text: "Öğrenciler")],
              showBack: false,
              showDots: false,
            ),
            const SizedBox(height: 24),

            // -------- DUYURULAR --------
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text("Duyurular",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            SizedBox(
              height: 160,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  StreamBuilder<List<String>>(
                    stream: widget.service.announcementsStream(),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Center(child: Text('Hata: ${snap.error}'));
                      }
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final list = snap.data ?? const [];
                      if (list.isEmpty) {
                        return const Center(child: Text("Duyuru yok."));
                      }
                      return PageView.builder(
                        controller: _annPage,
                        itemCount: list.length,
                        onPageChanged: (i) => setState(() => _annIndex = i),
                        itemBuilder: (context, i) {
                          final full = list[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0F000000),
                                    blurRadius: 16,
                                    offset: Offset(0, 8),
                                  )
                                ],
                              ),
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      full,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 15, color: Colors.black87),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.campaign,
                                      size: 20,
                                      color: Color(0xFF78A76D),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  Positioned(
                    bottom: 4,
                    child: StreamBuilder<List<String>>(
                      stream: widget.service.announcementsStream(),
                      builder: (context, snap) {
                        final count = (snap.data ?? const []).length;
                        if (count == 0) return const SizedBox.shrink();
                        return Row(
                          children: List.generate(
                            count,
                            (i) => Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == _annIndex
                                    ? const Color(0xFF78A76D)
                                    : Colors.grey.shade400,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            // -------- DUYURULAR BİTTİ --------

            const SizedBox(height: 18),

            // -------- ÖDEVLER --------
            Row(
              children: [
                const Text("Ödevler",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                if (widget.isTeacher)
                  IconButton(
                    tooltip: 'Ödev Ekle',
                    icon: const Icon(Icons.add_task),
                    onPressed: () async {
                      final title = TextEditingController();
                      final desc = TextEditingController();
                      DateTime? due;
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (_) => StatefulBuilder(
                          builder: (ctx, setS) => AlertDialog(
                            title: const Text('Ödev Ekle'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextField(
                                    controller: title,
                                    decoration: const InputDecoration(
                                        labelText: 'Başlık')),
                                TextField(
                                    controller: desc,
                                    decoration: const InputDecoration(
                                        labelText: 'Açıklama'),
                                    maxLines: 2),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.schedule, size: 18),
                                    const SizedBox(width: 8),
                                    Text(due == null
                                        ? 'Teslim tarihi seç'
                                        : _fmt(due)),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: () async {
                                        final picked = await showDatePicker(
                                          context: ctx,
                                          initialDate: DateTime.now()
                                              .add(const Duration(days: 1)),
                                          firstDate: DateTime(2020),
                                          lastDate: DateTime(2030),
                                        );
                                        if (picked != null)
                                          setS(() => due = picked);
                                      },
                                      child: const Text('Tarih Seç'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Vazgeç')),
                              ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Kaydet')),
                            ],
                          ),
                        ),
                      );
                      if (ok == true &&
                          title.text.trim().isNotEmpty &&
                          due != null) {
                        await widget.service.addHomework(
                          title: title.text.trim(),
                          description: desc.text.trim(),
                          dueDate: due!,
                        );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Ödev eklendi')));
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 160,
              child: StreamBuilder<List<Homework>>(
                stream: widget.service.homeworksStream(onlyUpcoming: true),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(child: Text('Hata: ${snap.error}'));
                  }
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final items = snap.data ?? const [];
                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        "Yaklaşan ödev yok.",
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    );
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final hw = items[i];
                      return Container(
                        width: 260,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0F000000),
                              blurRadius: 12,
                              offset: Offset(0, 6),
                            )
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(hw.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 16)),
                            const SizedBox(height: 6),
                            Text(
                              hw.description.isEmpty
                                  ? "Açıklama yok."
                                  : hw.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.black87),
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                const Icon(Icons.schedule, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  _fmt(hw.dueDate),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            )
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            // -------- ÖDEVLER BİTTİ --------

            const SizedBox(height: 18),

            // Öğrenci listesi butonu
            SizedBox(
              height: 56,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.people_alt_outlined),
                label: const Text("Öğrenci Listesine Git"),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => StudentListPage(service: widget.service),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // Takvim
            Row(
              children: [
                const Text(
                  "Takvim",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.arrow_forward_ios, size: 18),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CalendarPage(
                          service: widget.service,
                          isTeacher: widget.isTeacher,
                          initialSelectedDay: _selectedDay ?? _focusedDay,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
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
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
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
                    outsideDaysVisible: false,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: widget.isTeacher
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Duyuru Ekle'),
              onPressed: () async {
                final controller = TextEditingController();
                final text = await showDialog<String>(
                  context: context,
                  builder: (_) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: const Text('Duyuru Ekle'),
                    content: TextField(
                      controller: controller,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Metin',
                        hintText: 'Örn: Cuma 17:00 veli toplantısı',
                      ),
                      maxLines: 3,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Vazgeç'),
                      ),
                      ElevatedButton(
                        onPressed: () =>
                            Navigator.pop(context, controller.text.trim()),
                        child: const Text('Kaydet'),
                      ),
                    ],
                  ),
                );
                controller.dispose();
                if (text == null) return;

                final cleaned = text.replaceAll(RegExp(r'^"+|"+$'), '').trim();
                if (cleaned.isEmpty) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Boş metin kaydedilemez')),
                  );
                  return;
                }
                try {
                  await widget.service.addAnnouncement(cleaned);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Duyuru eklendi')),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Kaydedilemedi: $e')),
                  );
                }
              },
            )
          : null,
    );
  }
}
