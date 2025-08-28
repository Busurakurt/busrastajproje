// lib/anasayfa_tab.dart
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:table_calendar/table_calendar.dart';

// Sayfalar
import 'package:stajprojem/studentlist_page.dart';
import 'package:stajprojem/ui/widgets.dart';
import 'data/school_data_service.dart';
import 'package:stajprojem/data/models.dart';
import 'calender_page.dart';

// ==== Tema & Ölçüler ==== //
const _kGreen  = Color(0xFF78A76D); // orijinal yeşil
const _kPurple = Color(0xFF7E57C2); // orijinal mor

const _kGutter = 16.0;
const _kVSpace = 14.0;
const _kBigRadius = 20.0;
const _kCardShadow = BoxShadow(
  color: Color(0x14000000),
  blurRadius: 12,
  offset: Offset(0, 6),
);

// ekrana tek seferde sığması için daha kompakt yükseklikler
const _kAnnouncementHeight = 92.0;
const _kHomeworkHeight     = 140.0;
const _kCalendarHeight     = 185.0;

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
    this.userDisplayName,
  });

  final SchoolDataService service;
  final bool isTeacher;
  final String? userDisplayName;

  @override
  State<AnasayfaTab> createState() => _AnasayfaTabState();
}

class _AnasayfaTabState extends State<AnasayfaTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final PageController _annPage = PageController(viewportFraction: 1.0);
  final PageController _hwPage  = PageController(viewportFraction: 1.0);
  int _annIndex = 0;
  int _hwIndex  = 0;

  bool _lockParentScroll = false;

  late final Stream<List<String>> _announcements$;
  late final Stream<List<Homework>> _upcomingHomeworks$;

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  DateTime get _monthStart => DateTime(_focusedDay.year, _focusedDay.month, 1);
  DateTime get _monthEnd   => DateTime(_focusedDay.year, _focusedDay.month + 1, 0);

  late final String _userName =
  (widget.userDisplayName ?? '').trim().isEmpty
      ? 'Kullanıcı'
      : widget.userDisplayName!.trim();

  @override
  void initState() {
    super.initState();
    _announcements$ = widget.service.announcementsStream();
    _upcomingHomeworks$ = widget.service.homeworksStream(onlyUpcoming: true);
  }

  @override
  void dispose() {
    _annPage.dispose();
    _hwPage.dispose();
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
    super.build(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          physics: _lockParentScroll
              ? const NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),
          slivers: [
            // ==== AppBar (orijinal renkleriyle) ==== //
            SliverAppBar(
              pinned: true,
              expandedHeight: 136,
              toolbarHeight: 56,
              elevation: 0,
              scrolledUnderElevation: 0,
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              title: const Text(
                'Sınıf Paneli',
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
              centerTitle: true,
              actions: [
                if (widget.isTeacher)
                  IconButton(
                    tooltip: 'Duyuru Ekle',
                    icon: const Icon(Icons.add_alert, color: Colors.black54),
                    onPressed: _onAddAnnouncement,
                  ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipPath(
                      clipper: BottomWaveClipper(),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // >>> AppBar görseli: Sen uygun resmi assets'e koy
                          // Öneri: assets/images/appbar_school.png (sınıf/okul temalı)
                          Image.asset(
                            'assets/images/appbar_school.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withOpacity(.30),
                                  Colors.black.withOpacity(.05),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: _kGutter,
                      right: _kGutter,
                      bottom: 12,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Hoş geldin,',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _userName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: const [_kCardShadow],
                            ),
                            child: Text(
                              'Grade ${widget.service.classId}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _kGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ==== İçerik ==== //
            SliverToBoxAdapter(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(_kGutter, _kGutter, _kGutter, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- DUYURULAR --- //
                    const _CenteredSectionTitle(title: 'Duyurular'),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: _kAnnouncementHeight,
                      child: StreamBuilder<List<String>>(
                        stream: _announcements$,
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return const _ErrorCard(message: 'Duyurular yüklenirken hata oluştu');
                          }
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const _LoadingCard();
                          }
                          final list = snap.data ?? <String>[];
                          if (list.isEmpty) {
                            return const _EmptyCard(message: 'Henüz duyuru bulunmuyor');
                          }

                          final clamped = _annIndex.clamp(0, list.length - 1);
                          if (clamped != _annIndex) {
                            _annIndex = clamped;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (_annPage.hasClients) _annPage.jumpToPage(_annIndex);
                            });
                          }

                          return _Pager(
                            controller: _annPage,
                            length: list.length,
                            currentIndex: _annIndex,
                            onChanged: (i) => setState(() => _annIndex = i),
                            childBuilder: (_, i) => _AnnouncementCard(text: list[i]),
                            lockParent: _lockParentScroll,
                            onLockChanged: (v) => setState(() => _lockParentScroll = v),
                            dotColorActive: _kGreen,
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: _kVSpace + 4),

                    // --- ÖDEVLER --- //
                    Stack(
                      children: [
                        const _CenteredSectionTitle(title: 'Ödevler'),
                        if (widget.isTeacher)
                          Positioned(
                            right: 0,
                            top: -2,
                            child: Container(
                              decoration: BoxDecoration(
                                color: _kGreen,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: _kGreen.withOpacity(0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.add_task, color: Colors.white, size: 20),
                                tooltip: 'Ödev Ekle',
                                onPressed: _onAddHomework,
                                padding: const EdgeInsets.all(8),
                                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: _kHomeworkHeight,
                      child: StreamBuilder<List<Homework>>(
                        stream: _upcomingHomeworks$,
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return const _ErrorCard(message: 'Ödevler yüklenirken hata oluştu');
                          }
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const _LoadingCard();
                          }
                          final items = snap.data ?? <Homework>[];
                          if (items.isEmpty) {
                            return const _EmptyCard(message: 'Yaklaşan ödev bulunmuyor');
                          }

                          final clamped = _hwIndex.clamp(0, items.length - 1);
                          if (clamped != _hwIndex) {
                            _hwIndex = clamped;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (_hwPage.hasClients) _hwPage.jumpToPage(_hwIndex);
                            });
                          }

                          return _Pager(
                            controller: _hwPage,
                            length: items.length,
                            currentIndex: _hwIndex,
                            onChanged: (i) => setState(() => _hwIndex = i),
                            childBuilder: (_, i) => _HomeworkCardCompact(
                              hw: items[i],
                              isTeacher: widget.isTeacher,
                              onToggleDone: () => _toggleHomeworkDone(items[i]),
                            ),
                            lockParent: _lockParentScroll,
                            onLockChanged: (v) => setState(() => _lockParentScroll = v),
                            dotColorActive: _kGreen,
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: _kVSpace + 4),

                    // --- ÖĞRENCİ LİSTESİ --- //
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _kGreen,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(_kBigRadius),
                          ),
                        ),
                        icon: const Icon(Icons.people_alt_outlined, color: Colors.white),
                        label: const Text(
                          'Öğrenci Listesine Git',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => StudentListPage(service: widget.service),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: _kVSpace + 4),

                    // --- TAKVİM --- //
                    // Başlık ortada: _CenteredSectionTitle ile
                    _CenteredSectionTitle(
                      title: 'Takvim',
                      // sağa küçük "tam sayfa" oku koyuyoruz ama başlık ortada kalıyor
                      trailing: IconButton(
                        icon: const Icon(Icons.arrow_forward_ios, size: 18, color: _kGreen),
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
                    ),
                    const SizedBox(height: 8),

                    // Takvim kartı (compact)
                    Container(
                      height: _kCalendarHeight,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(_kBigRadius),
                        boxShadow: const [_kCardShadow],
                        border: Border.all(color: const Color(0x08000000)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: StreamBuilder<Set<DateTime>>(
                          stream: widget.service.eventDaysInRangeStream(_monthStart, _monthEnd),
                          builder: (context, snap) {
                            final daysWithEvents = snap.data ?? const <DateTime>{};

                            List _eventLoader(DateTime day) {
                              final d = DateTime(day.year, day.month, day.day);
                              return daysWithEvents.contains(d) ? const [1] : const [];
                            }

                            return TableCalendar(
                              focusedDay: _focusedDay,
                              firstDay: DateTime.utc(2020, 1, 1),
                              lastDay: DateTime.utc(2030, 12, 31),
                              calendarFormat: CalendarFormat.week,
                              availableCalendarFormats: const { CalendarFormat.week: 'Hafta' },
                              startingDayOfWeek: StartingDayOfWeek.monday,
                              sixWeekMonthsEnforced: false,
                              rowHeight: 34,
                              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                              onDaySelected: (selectedDay, focusedDay) {
                                setState(() {
                                  _selectedDay = selectedDay;
                                  _focusedDay = focusedDay;
                                });
                              },
                              onPageChanged: (newFocused) => setState(() => _focusedDay = newFocused),
                              eventLoader: _eventLoader,
                              headerStyle: const HeaderStyle(
                                formatButtonVisible: false,
                                titleCentered: true, // <<< başlık ortada
                                headerMargin: EdgeInsets.only(bottom: 8),
                                titleTextStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kGreen),
                                leftChevronIcon: Icon(Icons.chevron_left, color: _kGreen),
                                rightChevronIcon: Icon(Icons.chevron_right, color: _kGreen),
                              ),
                              daysOfWeekStyle: const DaysOfWeekStyle(
                                weekdayStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 11, color: Colors.black54),
                                weekendStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 11, color: Colors.black54),
                              ),
                              calendarStyle: CalendarStyle(
                                todayDecoration: BoxDecoration(color: _kGreen.withOpacity(.18), shape: BoxShape.circle),
                                selectedDecoration: const BoxDecoration(color: _kGreen, shape: BoxShape.circle),
                                outsideDaysVisible: false,
                                markerDecoration: const BoxDecoration(color: _kPurple, shape: BoxShape.circle),
                                markerSize: 5,
                                cellMargin: const EdgeInsets.all(3),
                                defaultTextStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                weekendTextStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.black54),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: widget.isTeacher
          ? FloatingActionButton.extended(
        backgroundColor: _kGreen,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Duyuru Ekle', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        onPressed: _onAddAnnouncement,
      )
          : null,
    );
  }

  // ==== Actions ==== //
  Future<void> _onAddAnnouncement() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kBigRadius)),
        title: const Text('Duyuru Ekle', style: TextStyle(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Duyuru Metni',
            hintText: 'Örn: Cuma 17:00 veli toplantısı',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: _kGreen, width: 2)),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogCtx).pop(), child: const Text('Vazgeç')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            onPressed: () => Navigator.of(dialogCtx).pop(controller.text.trim()),
            child: const Text('Kaydet', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text == null || text.isEmpty) return;

    try {
      await widget.service.addAnnouncement(text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Duyuru başarıyla eklendi'), backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Duyuru eklenirken hata oluştu: $e'), backgroundColor: Colors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
      );
    }
  }

  Future<void> _onAddHomework() async {
    final title = TextEditingController();
    final desc = TextEditingController();
    DateTime? due;

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kBigRadius)),
          title: const Text('Ödev Ekle', style: TextStyle(fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: InputDecoration(
                  labelText: 'Ödev Başlığı',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: _kGreen, width: 2)),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: desc,
                decoration: InputDecoration(
                  labelText: 'Açıklama (Opsiyonel)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: _kGreen, width: 2)),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _kGreen.withOpacity(.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _kGreen.withOpacity(.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.schedule, size: 20, color: _kGreen),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        due == null ? 'Teslim tarihi seçiniz' : _fmt(due),
                        style: TextStyle(fontWeight: FontWeight.w600, color: due == null ? Colors.grey.shade600 : Colors.black87),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kGreen,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now().add(const Duration(days: 1)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setS(() => due = picked);
                      },
                      child: const Text('Seç', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogCtx).pop(false), child: const Text('Vazgeç')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _kGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              onPressed: () {
                final t = title.text.trim();
                if (t.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ödev başlığı boş olamaz')));
                  return;
                }
                if (due == null) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Teslim tarihi seçiniz')));
                  return;
                }
                Navigator.of(dialogCtx).pop(true);
              },
              child: const Text('Kaydet', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (ok == true && due != null && title.text.trim().isNotEmpty) {
      try {
        await widget.service.addHomework(
          title: title.text.trim(),
          description: desc.text.trim(),
          dueDate: due!,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Ödev başarıyla eklendi'), backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ödev eklenirken hata oluştu: $e'), backgroundColor: Colors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
        );
      }
    }

    title.dispose();
    desc.dispose();
  }

  Future<void> _toggleHomeworkDone(Homework hw) async {
    try {
      await widget.service.setHomeworkDone(hw.id, !hw.isDone);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hw.isDone ? 'Tamamlandı geri alındı' : 'Ödev tamamlandı'),
          backgroundColor: _kGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydedilemedi: $e'), backgroundColor: Colors.red),
      );
    }
  }
}

// ==== Yardımcı bileşenler ==== //

// Başlık ortalı; sağda opsiyonel trailing (başlık yine ortada kalır)
class _CenteredSectionTitle extends StatelessWidget {
  const _CenteredSectionTitle({required this.title, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        const SizedBox(height: 24),
        Center(
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF2C3E50)),
          ),
        ),
        if (trailing != null) Positioned(right: 0, child: trailing!),
      ],
    );
  }
}

// Loading kartı
class _LoadingCard extends StatelessWidget {
  const _LoadingCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_kBigRadius),
        boxShadow: const [_kCardShadow],
        border: Border.all(color: const Color(0x08000000)),
      ),
      child: const Center(
        child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(_kGreen)),
      ),
    );
  }
}

// Error kartı
class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(_kBigRadius),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade400, size: 32),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// Empty state kartı
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(_kBigRadius),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, color: Colors.grey.shade400, size: 32),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// Genel pager kabuğu
class _Pager extends StatelessWidget {
  const _Pager({
    required this.controller,
    required this.length,
    required this.currentIndex,
    required this.onChanged,
    required this.childBuilder,
    required this.lockParent,
    required this.onLockChanged,
    required this.dotColorActive,
  });

  final PageController controller;
  final int length;
  final int currentIndex;
  final ValueChanged<int> onChanged;
  final Widget Function(BuildContext, int) childBuilder;
  final bool lockParent;
  final ValueChanged<bool> onLockChanged;
  final Color dotColorActive;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.axis == Axis.horizontal) {
          if (n is ScrollStartNotification) { if (!lockParent) onLockChanged(true); return true; }
          if (n is ScrollUpdateNotification) return true;
          if (n is ScrollEndNotification || (n is UserScrollNotification && n.direction == ScrollDirection.idle)) {
            if (lockParent) onLockChanged(false);
            return true;
          }
        }
        return false;
      },
      child: PageView.builder(
        controller: controller,
        physics: const PageScrollPhysics(),
        itemCount: length,
        onPageChanged: onChanged,
        itemBuilder: (ctx, i) => Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(_kBigRadius),
            boxShadow: const [_kCardShadow],
            border: Border.all(color: const Color(0x08000000)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 22), // dots için alttan 22
                  child: childBuilder(ctx, i),
                ),
              ),
              Positioned(
                bottom: 6,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    length,
                        (j) => Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: j == currentIndex ? dotColorActive : Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: _kGreen.withOpacity(.12), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.campaign, size: 18, color: _kGreen),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.35, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

// ---- Kavisli alt kesim ---- //
class BottomWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()..lineTo(0, size.height * 0.82);
    final c1 = Offset(size.width * 0.25, size.height * 0.95);
    final e1 = Offset(size.width * 0.5, size.height * 0.88);
    path.quadraticBezierTo(c1.dx, c1.dy, e1.dx, e1.dy);
    final c2 = Offset(size.width * 0.75, size.height * 0.81);
    final e2 = Offset(size.width, size.height * 0.90);
    path.quadraticBezierTo(c2.dx, c2.dy, e2.dx, e2.dy);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ---- Ödev Kartı: sağ-üst "tamamlandı" butonu Firebase'e yazar ---- //
class _HomeworkCardCompact extends StatelessWidget {
  const _HomeworkCardCompact({
    required this.hw,
    required this.isTeacher,
    required this.onToggleDone,
  });

  final Homework hw;
  final bool isTeacher;
  final VoidCallback onToggleDone;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isOverdue = hw.dueDate != null && hw.dueDate!.isBefore(today);
    final daysUntil = hw.dueDate != null ? hw.dueDate!.difference(today).inDays : null;

    Color _accent() => hw.isDone
        ? _kGreen
        : isOverdue
        ? Colors.red.shade600
        : (daysUntil != null && daysUntil <= 1)
        ? Colors.orange.shade700
        : _kGreen;

    Color _fill() => hw.isDone
        ? _kGreen.withOpacity(.10)
        : isOverdue
        ? Colors.red.shade50
        : (daysUntil != null && daysUntil <= 1)
        ? Colors.orange.shade50
        : _kGreen.withOpacity(.06);

    Color _border() => hw.isDone
        ? _kGreen.withOpacity(.35)
        : isOverdue
        ? Colors.red.shade200
        : (daysUntil != null && daysUntil <= 1)
        ? Colors.orange.shade200
        : _kGreen.withOpacity(.2);

    return Stack(
      children: [
        // içerik
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: _fill(), borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.assignment, size: 18, color: _accent()),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hw.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.black87),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              hw.description.isEmpty ? 'Açıklama yok.' : hw.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.black54, height: 1.25, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: _fill(), borderRadius: BorderRadius.circular(16), border: Border.all(color: _border())),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule, size: 14, color: _accent()),
                  const SizedBox(width: 6),
                  Text(
                    hw.dueDate == null
                        ? 'Tarih yok'
                        : '${hw.dueDate!.day.toString().padLeft(2, '0')}.'
                        '${hw.dueDate!.month.toString().padLeft(2, '0')}.'
                        '${hw.dueDate!.year}',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: _accent()),
                  ),
                ],
              ),
            ),
          ],
        ),

        // sağ-üst "tamamlandı" toggle
        if (isTeacher)
          Positioned(
            right: -4,
            top: -4,
            child: IconButton(
              icon: Icon(
                hw.isDone ? Icons.check_circle : Icons.check_circle_outline,
                color: hw.isDone ? _kGreen : Colors.grey.shade400,
              ),
              tooltip: hw.isDone ? 'Tamamlandı: Geri Al' : 'Tamamlandı olarak işaretle',
              onPressed: onToggleDone,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          ),
      ],
    );
  }
}
