// lib/brain_games_page.dart
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

const _kGreen = Color(0xFF2E7D32);
const _kLightGreen = Color(0xFF4CAF50);
const _kBg = Color(0xFFF6F7FB);

class BrainGamesPage extends StatefulWidget {
  const BrainGamesPage({super.key});
  @override
  State<BrainGamesPage> createState() => _BrainGamesPageState();
}

class _BrainGamesPageState extends State<BrainGamesPage>
    with SingleTickerProviderStateMixin {
  bool _mute = false;
  bool _haptics = true;
  bool _colorBlind = false;
  bool _highContrast = false;
  String _vocabLevel = 'A1'; // A1 | A2 | ALL

  late final TabController _tabCtrl;
  String? _uid;
  String? _classId;

  final _quickKey = GlobalKey<_QuickMathGameState>();
  final _stroopKey = GlobalKey<_StroopGameState>();
  final _vocabKey = GlobalKey<_VocabGameState>();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _fetchClassId();
  }

  Future<void> _fetchClassId() async {
    final u = _uid;
    if (u == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(u)
        .get();
    setState(() => _classId = (doc.data()?['classId'] as String?)?.trim());
  }

  void _toggleMute() => setState(() => _mute = !_mute);
  void _toggleHaptics() => setState(() => _haptics = !_haptics);
  void _toggleColorBlind() => setState(() => _colorBlind = !_colorBlind);
  void _toggleHighContrast() => setState(() => _highContrast = !_highContrast);

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w700,
      letterSpacing: .2,
      fontSize: 18 * MediaQuery.textScalerOf(context).scale(1),
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
          backgroundColor: _kGreen,
          elevation: 0,
          centerTitle: true,
          title: Text(
            'Zeka Oyunları',
            style: titleStyle,
            semanticsLabel: 'Zeka Oyunları',
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Ayarlar',
              icon: const Icon(Icons.settings, color: Colors.white),
              onSelected: (v) {
                if (v == 'mute')
                  _toggleMute();
                else if (v == 'haptic')
                  _toggleHaptics();
                else if (v == 'cb')
                  _toggleColorBlind();
                else if (v == 'contrast')
                  _toggleHighContrast();
                else if (v.startsWith('lvl:')) {
                  _vocabLevel = v.substring(4); // A1/A2/ALL
                }
                setState(() {});
              },
              itemBuilder: (_) => [
                CheckedPopupMenuItem(
                  checked: _mute,
                  value: 'mute',
                  child: const Text('Sesi kapat'),
                ),
                CheckedPopupMenuItem(
                  checked: _haptics,
                  value: 'haptic',
                  child: const Text('Haptik'),
                ),
                CheckedPopupMenuItem(
                  checked: _colorBlind,
                  value: 'cb',
                  child: const Text('Renk körlüğü modu'),
                ),
                CheckedPopupMenuItem(
                  checked: _highContrast,
                  value: 'contrast',
                  child: const Text('Yüksek kontrast'),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  enabled: false,
                  child: Text(
                    'Kelime seviyesi: $_vocabLevel',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                CheckedPopupMenuItem(
                  checked: _vocabLevel == 'A1',
                  value: 'lvl:A1',
                  child: const Text('A1'),
                ),
                CheckedPopupMenuItem(
                  checked: _vocabLevel == 'A2',
                  value: 'lvl:A2',
                  child: const Text('A2'),
                ),
                CheckedPopupMenuItem(
                  checked: _vocabLevel == 'ALL',
                  value: 'lvl:ALL',
                  child: const Text('Tümü'),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            controller: _tabCtrl,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(
                icon: Icon(Icons.calculate_outlined),
                text: 'Hızlı Matematik',
              ),
              Tab(icon: Icon(Icons.palette_outlined), text: 'Renk–Kelime'),
              Tab(icon: Icon(Icons.book_outlined), text: 'Kelimeler'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (_classId != null)
              _HomeworkBanner(
                classId: _classId!,
                onApply: (targetGame) {
                  if (targetGame == 'quick_math') {
                    _tabCtrl.index = 0;
                    _quickKey.currentState?.togglePlay();
                  } else if (targetGame == 'stroop') {
                    _tabCtrl.index = 1;
                    _stroopKey.currentState?.togglePlay();
                  } else if (targetGame == 'simon' || targetGame == 'vocab') {
                    _tabCtrl.index = 2;
                    _vocabKey.currentState?.togglePlay();
                  }
                },
              ),
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  _QuickMathGame(
                    key: _quickKey,
                    settings: _GameSettings(
                      mute: _mute,
                      haptics: _haptics,
                      colorBlind: _colorBlind,
                      highContrast: _highContrast,
                      uid: _uid,
                      classId: _classId,
                    ),
                  ),
                  _StroopGame(
                    key: _stroopKey,
                    settings: _GameSettings(
                      mute: _mute,
                      haptics: _haptics,
                      colorBlind: _colorBlind,
                      highContrast: _highContrast,
                      uid: _uid,
                      classId: _classId,
                    ),
                  ),
                  _VocabGame(
                    key: _vocabKey,
                    settings: _GameSettings(
                      mute: _mute,
                      haptics: _haptics,
                      colorBlind: _colorBlind,
                      highContrast: _highContrast,
                      uid: _uid,
                      classId: _classId,
                    ),
                    level: _vocabLevel,
                  ),
                ],
              ),
            ),
            if (_classId != null)
              _LeaderboardBar(
                classId: _classId!,
                gameKey: ['quick_math', 'stroop', 'vocab'][_tabCtrl.index],
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/* ============================== MODEL / HELPERS ============================== */

class _GameSettings {
  final bool mute;
  final bool haptics;
  final bool colorBlind;
  final bool highContrast;
  final String? uid;
  final String? classId;
  const _GameSettings({
    required this.mute,
    required this.haptics,
    required this.colorBlind,
    required this.highContrast,
    required this.uid,
    required this.classId,
  });
}

class _ScoreService {
  static final _db = FirebaseFirestore.instance;
  static Future<void> updateHighScore({
    required String game,
    required int score,
    required String? uid,
    required String? classId,
  }) async {
    if (uid == null) return;
    final doc = _db.collection('users').doc(uid).collection('scores').doc(game);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(doc);
      final prev = (snap.data()?['best'] ?? 0) as int;
      if (score > prev) {
        tx.set(doc, {
          'best': score,
          'updatedAt': FieldValue.serverTimestamp(),
          'game': game,
          'classId': classId,
          'uid': uid,
        }, SetOptions(merge: true));
      }
    });
  }

  static Stream<int> highScoreStream({
    required String game,
    required String? uid,
  }) {
    if (uid == null) return const Stream<int>.empty();
    return _db
        .collection('users')
        .doc(uid)
        .collection('scores')
        .doc(game)
        .snapshots()
        .map((s) => (s.data()?['best'] ?? 0) as int);
  }

  static Future<void> addBadge({
    required String? uid,
    required String id,
    required String title,
  }) async {
    if (uid == null) return;
    await _db.collection('users').doc(uid).collection('badges').doc(id).set({
      'title': title,
      'earnedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> updateStreak({required String? uid}) async {
    if (uid == null) return;
    final doc = _db
        .collection('users')
        .doc(uid)
        .collection('meta')
        .doc('streak');
    await _db.runTransaction((tx) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final snap = await tx.get(doc);
      final data = snap.data();
      final last = (data?['last'] as Timestamp?)?.toDate();
      int count = (data?['count'] ?? 0) as int;
      if (last == null) {
        count = 1;
      } else {
        final lastDay = DateTime(last.year, last.month, last.day);
        if (today.difference(lastDay).inDays == 1)
          count += 1;
        else if (today.difference(lastDay).inDays > 1)
          count = 1;
      }
      tx.set(doc, {
        'last': Timestamp.fromDate(today),
        'count': count,
      }, SetOptions(merge: true));
    });
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> classLeaderboard({
    required String classId,
    required String game,
  }) {
    return _db
        .collectionGroup('scores')
        .where('game', isEqualTo: game)
        .where('classId', isEqualTo: classId)
        .orderBy('best', descending: true)
        .limit(10)
        .snapshots();
  }
}

/* ============================== LEADERBOARD BAR ============================== */

class _LeaderboardBar extends StatelessWidget {
  const _LeaderboardBar({required this.classId, required this.gameKey});
  final String classId;
  final String gameKey;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _ScoreService.classLeaderboard(classId: classId, game: gameKey),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox(height: 0);
        return Container(
          height: 64,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 6),
            ],
          ),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final best = d['best'] ?? 0;
              final you = d['uid'] == FirebaseAuth.instance.currentUser?.uid;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: you ? _kLightGreen.withOpacity(.12) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: you ? _kLightGreen : Colors.black12,
                  ),
                ),
                child: Row(
                  children: [
                    if (i == 0)
                      const Icon(Icons.emoji_events, color: Colors.amber),
                    const SizedBox(width: 6),
                    Text(
                      '#${i + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 6),
                    Text('Skor: $best'),
                  ],
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemCount: docs.length,
          ),
        );
      },
    );
  }
}

/* ============================== GÖREV BANNER’I =============================== */

class _HomeworkBanner extends StatelessWidget {
  const _HomeworkBanner({required this.classId, required this.onApply});
  final String classId;
  final void Function(String gameKey) onApply;

  @override
  Widget build(BuildContext context) {
    final q = FirebaseFirestore.instance
        .collection('classes')
        .doc(classId)
        .collection('homework')
        .where('type', isEqualTo: 'game')
        .where('active', isEqualTo: true)
        .limit(1)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: q,
      builder: (context, snap) {
        final doc = snap.data?.docs.firstOrNull;
        if (doc == null) return const SizedBox.shrink();
        final data = doc.data();
        final game = (data['game'] ?? '') as String;
        final title = (data['title'] ?? 'Oyun Görevi') as String;
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 6),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.assignment_turned_in, color: _kGreen),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: () => onApply(game),
                child: const Text('Başlat'),
              ),
            ],
          ),
        );
      },
    );
  }
}

/* ============================== 1) HIZLI MATEMATİK =========================== */

class _QuickMathGame extends StatefulWidget {
  const _QuickMathGame({super.key, required this.settings});
  final _GameSettings settings;
  @override
  State<_QuickMathGame> createState() => _QuickMathGameState();
}

class _QuickMathGameState extends State<_QuickMathGame> {
  final _rnd = math.Random();
  int _a = 0, _b = 0, _ans = 0;
  String _op = '+';
  List<int> _options = [];
  int _score = 0;
  int _timeLeft = 45;
  Timer? _timer;
  bool _running = false;
  bool _paused = false;
  bool _celebrate = false;

  int _correct = 0, _wrong = 0;
  final List<int> _rt = [];
  DateTime? _qStart;
  bool _ending = false;

  String get fabText =>
      _running ? (_paused ? 'Devam Et' : 'Duraklat') : 'Başla';

  void _pause() {
    _timer?.cancel();
    setState(() => _paused = true);
  }

  void _resume() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || !_running || _paused) {
        t.cancel();
        return;
      }
      setState(() {
        _timeLeft--;
      });
      if (_timeLeft <= 0) {
        t.cancel();
        _endRun();
      }
    });
    setState(() => _paused = false);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
      _ending = false;
      _score = 0;
      _timeLeft = 45;
      _options = [];
      _correct = 0;
      _wrong = 0;
      _rt.clear();
      _qStart = null;
    });
  }

  void togglePlay() {
    if (!_running) {
      _start();
      return;
    }
    _paused ? _resume() : _pause();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _score = 0;
    _timeLeft = 45;
    _running = true;
    _paused = false;
    _ending = false;
    _correct = 0;
    _wrong = 0;
    _rt.clear();
    _nextQ();
    _resume();
    setState(() {});
  }

  Future<void> _endRun() async {
    if (_ending) return;
    _ending = true;
    _running = false;
    _paused = false;
    _timer?.cancel();
    Future.wait([
      _ScoreService.updateHighScore(
        game: 'quick_math',
        score: _score,
        uid: widget.settings.uid,
        classId: widget.settings.classId,
      ),
      _ScoreService.updateStreak(uid: widget.settings.uid),
    ]).timeout(const Duration(seconds: 3)).catchError((_) {});
    if (!mounted) return;
    await _showReport();
    _ending = false;
  }

  void _nextQ() {
    final add = _rnd.nextBool();
    _a = _rnd.nextInt(20) + 1;
    _b = _rnd.nextInt(20) + 1;
    _op = add ? '+' : '-';
    if (!add && _a < _b) {
      final t = _a;
      _a = _b;
      _b = t;
    }
    _ans = add ? _a + _b : _a - _b;
    final s = <int>{_ans};
    while (s.length < 4) {
      s.add(_ans + (_rnd.nextInt(11) - 5));
    }
    _options = s.toList()..shuffle(_rnd);
    _qStart = DateTime.now();
  }

  Future<void> _choose(int v) async {
    if (!_running || _paused) return;
    final ok = v == _ans;
    _score += ok ? 1 : 0;
    ok ? _correct++ : _wrong++;
    final rt = DateTime.now()
        .difference(_qStart ?? DateTime.now())
        .inMilliseconds;
    _rt.add(rt);
    if (!widget.settings.mute) {
      try {
        await SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }
    if (widget.settings.haptics) {
      ok ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    }
    if (ok) _pulse();
    setState(() {
      _nextQ();
    });
  }

  Future<void> _pulse() async {
    setState(() => _celebrate = true);
    await Future.delayed(const Duration(milliseconds: 220));
    if (mounted) setState(() => _celebrate = false);
  }

  Future<void> _showReport() async {
    final avg = _rt.isEmpty ? 0 : _rt.reduce((a, b) => a + b) ~/ _rt.length;
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Oturum Bitti'),
        content: Text(
          'Skor: $_score\nDoğru: $_correct  Yanlış: $_wrong\nOrtalama tepki: ${avg}ms',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final text =
                  'Hızlı Matematik skor: $_score (Doğru: $_correct, Yanlış: $_wrong)';
              await Clipboard.setData(ClipboardData(text: text));
              try {
                Get.toNamed('/chat');
              } catch (_) {}
            },
            child: const Text('Sohbette paylaş'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, c) {
        final maxW = c.maxWidth;
        final tileW = math.max(120.0, (maxW - 16 * 2 - 12 * 2) / 2);
        final borderClr = widget.settings.highContrast
            ? Colors.black
            : _kLightGreen;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight - 32),
            child: Column(
              children: [
                _GameCard(
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            _running ? '$_a $_op $_b = ?' : 'Hazır mısın?',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: _kGreen,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: Text(
                              _paused ? 'Duraklatıldı' : '',
                              style: const TextStyle(color: Colors.redAccent),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: _options
                            .map(
                              (e) => Semantics(
                                label: 'Cevap $e',
                                button: true,
                                child: SizedBox(
                                  width: tileW,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: _kGreen,
                                      side: BorderSide(
                                        color: borderClr,
                                        width: 1.2,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                    ),
                                    onPressed: _running && !_paused
                                        ? () => _choose(e)
                                        : null,
                                    child: Text(
                                      '$e',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      AnimatedScale(
                        scale: _celebrate ? 1.2 : 0.0,
                        duration: const Duration(milliseconds: 220),
                        child: const Icon(
                          Icons.emoji_events,
                          color: _kLightGreen,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _StatusRow(
                  score: _score,
                  timeLeft: _timeLeft,
                  running: _running,
                  paused: _paused,
                  onStart: togglePlay,
                  onReset: _reset,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/* ============================== 2) STROOP ==================================== */

class _StroopGame extends StatefulWidget {
  const _StroopGame({super.key, required this.settings});
  final _GameSettings settings;
  @override
  State<_StroopGame> createState() => _StroopGameState();
}

class _StroopGameState extends State<_StroopGame> {
  final _rnd = math.Random();
  static const _names = ['KIRMIZI', 'YEŞİL', 'MAVİ', 'SARI'];
  static const _colors = [Colors.red, _kGreen, Colors.blue, Colors.amber];
  static const _cbNames = ['KAHVER.', 'TURKUAZ', 'LACİVERT', 'GRİ'];
  static const _cbColors = [
    Colors.brown,
    Colors.teal,
    Colors.indigo,
    Colors.grey,
  ];
  static const _shapes = ['■', '◆', '●', '▲'];

  late String _shownWord;
  late Color _inkColor;
  List<int> _choices = [0, 1, 2, 3];
  int _score = 0, _timeLeft = 45;
  bool _running = false, _paused = false;
  Timer? _timer;
  bool _celebrate = false;
  int _correct = 0, _wrong = 0;
  final List<int> _rt = [];
  DateTime? _startAt;
  bool _ending = false;

  String get fabText =>
      _running ? (_paused ? 'Devam Et' : 'Duraklat') : 'Başla';

  void _pause() {
    _timer?.cancel();
    setState(() => _paused = true);
  }

  void _resume() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || !_running || _paused) {
        t.cancel();
        return;
      }
      setState(() {
        _timeLeft--;
      });
      if (_timeLeft <= 0) {
        t.cancel();
        _endRun();
      }
    });
    setState(() => _paused = false);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
      _ending = false;
      _score = 0;
      _timeLeft = 45;
      _choices = [0, 1, 2, 3];
      _shownWord = 'Hazır mısın?';
      _inkColor = _kGreen;
      _correct = 0;
      _wrong = 0;
      _rt.clear();
      _startAt = null;
      _celebrate = false;
    });
  }

  void togglePlay() {
    if (!_running) {
      _start();
      return;
    }
    _paused ? _resume() : _pause();
  }

  @override
  void initState() {
    super.initState();
    _shownWord = 'Hazır mısın?';
    _inkColor = _kGreen;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _score = 0;
    _timeLeft = 45;
    _running = true;
    _paused = false;
    _ending = false;
    _correct = 0;
    _wrong = 0;
    _rt.clear();
    _startAt = DateTime.now();
    _nextRound();
    _resume();
  }

  Future<void> _endRun() async {
    if (_ending) return;
    _ending = true;
    _running = false;
    _paused = false;
    _timer?.cancel();
    Future.wait([
      _ScoreService.updateHighScore(
        game: 'stroop',
        score: _score,
        uid: widget.settings.uid,
        classId: widget.settings.classId,
      ),
      _ScoreService.updateStreak(uid: widget.settings.uid),
    ]).timeout(const Duration(seconds: 3)).catchError((_) {});
    if (!mounted) return;
    final avg = _rt.isEmpty ? 0 : _rt.reduce((a, b) => a + b) ~/ _rt.length;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Oturum Bitti'),
        content: Text(
          'Skor: $_score\nDoğru: $_correct  Yanlış: $_wrong\nOrtalama tepki: ${avg}ms',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final text =
                  'Renk–Kelime skor: $_score (Doğru: $_correct, Yanlış: $_wrong)';
              await Clipboard.setData(ClipboardData(text: text));
              try {
                Get.toNamed('/chat');
              } catch (_) {}
            },
            child: const Text('Sohbette paylaş'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
    _ending = false;
  }

  void _nextRound() {
    final idxW = _rnd.nextInt(4);
    final idxC = _rnd.nextInt(4);
    _shownWord = (widget.settings.colorBlind ? _cbNames : _names)[idxW];
    _inkColor = (widget.settings.colorBlind ? _cbColors : _colors)[idxC];
    _choices = [0, 1, 2, 3]..shuffle(_rnd);
  }

  Future<void> _pick(int colorIndex) async {
    if (!_running || _paused) return;
    final colors = widget.settings.colorBlind ? _cbColors : _colors;
    final correctIdx = colors.indexOf(_inkColor);
    final ok = colorIndex == correctIdx;
    _score += ok ? 1 : 0;
    ok ? _correct++ : _wrong++;
    final rt = DateTime.now()
        .difference(_startAt ?? DateTime.now())
        .inMilliseconds;
    _rt.add(rt);
    if (!widget.settings.mute) {
      try {
        await SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }
    if (widget.settings.haptics) {
      ok ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    }
    if (ok) _pulse();
    setState(() {
      _nextRound();
    });
    if (_score == 10) {
      _ScoreService.addBadge(
        uid: widget.settings.uid,
        id: 'stroop10',
        title: 'Stroop 10 Puan',
      );
    }
  }

  Future<void> _pulse() async {
    setState(() => _celebrate = true);
    await Future.delayed(const Duration(milliseconds: 220));
    if (mounted) setState(() => _celebrate = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.settings.colorBlind ? _cbColors : _colors;
    final names = widget.settings.colorBlind ? _cbNames : _names;
    final labels = widget.settings.colorBlind
        ? List.generate(4, (i) => '${_shapes[i]} ${names[i]}')
        : names;

    return LayoutBuilder(
      builder: (ctx, c) {
        final maxW = c.maxWidth;
        final tileW = math.max(120.0, (maxW - 16 * 2 - 12 * 2) / 2);
        final borderColor = widget.settings.highContrast
            ? Colors.black
            : colors[0].withOpacity(.7);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight - 32),
            child: Column(
              children: [
                _GameCard(
                  child: Column(
                    children: [
                      Text(
                        _shownWord,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: _inkColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Görev: Yazının MÜREKKEP RENGİNİ seç',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: List.generate(4, (i) {
                          final idx = _choices[i];
                          final clr = colors[idx];
                          return Semantics(
                            label: 'Seçenek ${labels[idx]}',
                            button: true,
                            child: SizedBox(
                              width: tileW,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: clr,
                                  side: BorderSide(
                                    color: widget.settings.highContrast
                                        ? Colors.black
                                        : clr,
                                    width: 1.4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                                onPressed: _running && !_paused
                                    ? () => _pick(idx)
                                    : null,
                                child: Text(
                                  labels[idx],
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      AnimatedScale(
                        scale: _celebrate ? 1.2 : 0.0,
                        duration: const Duration(milliseconds: 220),
                        child: const Icon(
                          Icons.emoji_events,
                          color: _kLightGreen,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _StatusRow(
                  score: _score,
                  timeLeft: _timeLeft,
                  running: _running,
                  paused: _paused,
                  onStart: togglePlay,
                  onReset: _reset,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/* ============================== 3) KELİME OYUNU ============================== */

class _VocabGame extends StatefulWidget {
  const _VocabGame({super.key, required this.settings, required this.level});
  final _GameSettings settings;
  final String level; // 'A1' | 'A2' | 'ALL'
  @override
  State<_VocabGame> createState() => _VocabGameState();
}

class _VocabGameState extends State<_VocabGame> {
  final _rnd = math.Random();

  static const List<Map<String, String>> _WORDS = [
    {'en': 'apple', 'tr': 'elma', 'lvl': 'A1'},
    {'en': 'banana', 'tr': 'muz', 'lvl': 'A1'},
    {'en': 'orange', 'tr': 'portakal', 'lvl': 'A1'},
    {'en': 'grape', 'tr': 'üzüm', 'lvl': 'A1'},
    {'en': 'water', 'tr': 'su', 'lvl': 'A1'},
    {'en': 'milk', 'tr': 'süt', 'lvl': 'A1'},
    {'en': 'bread', 'tr': 'ekmek', 'lvl': 'A1'},
    {'en': 'egg', 'tr': 'yumurta', 'lvl': 'A1'},
    {'en': 'cheese', 'tr': 'peynir', 'lvl': 'A1'},
    {'en': 'teacher', 'tr': 'öğretmen', 'lvl': 'A1'},
    {'en': 'student', 'tr': 'öğrenci', 'lvl': 'A1'},
    {'en': 'school', 'tr': 'okul', 'lvl': 'A1'},
    {'en': 'book', 'tr': 'kitap', 'lvl': 'A1'},
    {'en': 'pencil', 'tr': 'kurşun kalem', 'lvl': 'A2'},
    {'en': 'pen', 'tr': 'tükenmez kalem', 'lvl': 'A2'},
    {'en': 'eraser', 'tr': 'silgi', 'lvl': 'A2'},
    {'en': 'desk', 'tr': 'sıra', 'lvl': 'A2'},
    {'en': 'chair', 'tr': 'sandalye', 'lvl': 'A2'},
    {'en': 'door', 'tr': 'kapı', 'lvl': 'A1'},
    {'en': 'window', 'tr': 'pencere', 'lvl': 'A2'},
    {'en': 'cat', 'tr': 'kedi', 'lvl': 'A1'},
    {'en': 'dog', 'tr': 'köpek', 'lvl': 'A1'},
    {'en': 'bird', 'tr': 'kuş', 'lvl': 'A1'},
    {'en': 'fish', 'tr': 'balık', 'lvl': 'A1'},
    {'en': 'sun', 'tr': 'güneş', 'lvl': 'A1'},
    {'en': 'moon', 'tr': 'ay', 'lvl': 'A1'},
    {'en': 'star', 'tr': 'yıldız', 'lvl': 'A1'},
    {'en': 'rain', 'tr': 'yağmur', 'lvl': 'A2'},
    {'en': 'snow', 'tr': 'kar', 'lvl': 'A2'},
    {'en': 'wind', 'tr': 'rüzgar', 'lvl': 'A2'},
    {'en': 'red', 'tr': 'kırmızı', 'lvl': 'A1'},
    {'en': 'blue', 'tr': 'mavi', 'lvl': 'A1'},
    {'en': 'green', 'tr': 'yeşil', 'lvl': 'A1'},
    {'en': 'yellow', 'tr': 'sarı', 'lvl': 'A1'},
    {'en': 'black', 'tr': 'siyah', 'lvl': 'A1'},
    {'en': 'white', 'tr': 'beyaz', 'lvl': 'A1'},
    {'en': 'family', 'tr': 'aile', 'lvl': 'A1'},
    {'en': 'mother', 'tr': 'anne', 'lvl': 'A1'},
    {'en': 'father', 'tr': 'baba', 'lvl': 'A1'},
    {'en': 'sister', 'tr': 'kız kardeş', 'lvl': 'A1'},
    {'en': 'brother', 'tr': 'erkek kardeş', 'lvl': 'A1'},
    {'en': 'baby', 'tr': 'bebek', 'lvl': 'A1'},
    {'en': 'happy', 'tr': 'mutlu', 'lvl': 'A1'},
    {'en': 'sad', 'tr': 'üzgün', 'lvl': 'A1'},
    {'en': 'big', 'tr': 'büyük', 'lvl': 'A1'},
    {'en': 'small', 'tr': 'küçük', 'lvl': 'A1'},
    {'en': 'hot', 'tr': 'sıcak', 'lvl': 'A1'},
    {'en': 'cold', 'tr': 'soğuk', 'lvl': 'A1'},
    {'en': 'fast', 'tr': 'hızlı', 'lvl': 'A2'},
    {'en': 'slow', 'tr': 'yavaş', 'lvl': 'A2'},
    {'en': 'run', 'tr': 'koşmak', 'lvl': 'A2'},
    {'en': 'walk', 'tr': 'yürümek', 'lvl': 'A2'},
    {'en': 'eat', 'tr': 'yemek', 'lvl': 'A1'},
    {'en': 'drink', 'tr': 'içmek', 'lvl': 'A1'},
    {'en': 'sleep', 'tr': 'uyumak', 'lvl': 'A1'},
    {'en': 'read', 'tr': 'okumak', 'lvl': 'A1'},
    {'en': 'write', 'tr': 'yazmak', 'lvl': 'A1'},
    {'en': 'open', 'tr': 'açmak', 'lvl': 'A1'},
    {'en': 'close', 'tr': 'kapatmak', 'lvl': 'A1'},
    {'en': 'sit', 'tr': 'oturmak', 'lvl': 'A2'},
    {'en': 'stand', 'tr': 'ayağa kalkmak', 'lvl': 'A2'},
    {'en': 'hello', 'tr': 'merhaba', 'lvl': 'A1'},
    {'en': 'goodbye', 'tr': 'güle güle', 'lvl': 'A1'},
    {'en': 'please', 'tr': 'lütfen', 'lvl': 'A1'},
    {'en': 'thank you', 'tr': 'teşekkür ederim', 'lvl': 'A1'},
  ];

  late Map<String, String> _current;
  late List<String> _options;
  int _correctIdx = 0;

  int _score = 0, _timeLeft = 45;
  bool _running = false, _paused = false;
  Timer? _timer;
  bool _celebrate = false;

  int _correct = 0, _wrong = 0;
  final List<int> _rt = [];
  DateTime? _startAt;
  bool _ending = false;

  bool _feedback = false;
  int? _chosenIdx;

  String get fabText =>
      _running ? (_paused ? 'Devam Et' : 'Duraklat') : 'Başla';

  void _pause() {
    _timer?.cancel();
    setState(() => _paused = true);
  }

  void _resume() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || !_running || _paused) {
        t.cancel();
        return;
      }
      setState(() {
        _timeLeft--;
      });
      if (_timeLeft <= 0) {
        t.cancel();
        _endRun();
      }
    });
    setState(() => _paused = false);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
      _ending = false;
      _score = 0;
      _timeLeft = 45;
      _options = const ['', '', '', ''];
      _correct = 0;
      _wrong = 0;
      _rt.clear();
      _startAt = null;
      _feedback = false;
      _chosenIdx = null;
      _celebrate = false;
      _current = _WORDS.first;
    });
  }

  void togglePlay() {
    if (!_running) {
      _start();
      return;
    }
    _paused ? _resume() : _pause();
  }

  @override
  void initState() {
    super.initState();
    _current = _WORDS.first;
    _options = const ['', '', '', ''];
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _score = 0;
    _timeLeft = 45;
    _running = true;
    _paused = false;
    _ending = false;
    _correct = 0;
    _wrong = 0;
    _rt.clear();
    _startAt = DateTime.now();
    _nextRound();
    _resume();
  }

  Future<void> _endRun() async {
    if (_ending) return;
    _ending = true;
    _running = false;
    _paused = false;
    _timer?.cancel();
    Future.wait([
      _ScoreService.updateHighScore(
        game: 'vocab',
        score: _score,
        uid: widget.settings.uid,
        classId: widget.settings.classId,
      ),
      _ScoreService.updateStreak(uid: widget.settings.uid),
    ]).timeout(const Duration(seconds: 3)).catchError((_) {});
    if (!mounted) return;
    final avg = _rt.isEmpty ? 0 : _rt.reduce((a, b) => a + b) ~/ _rt.length;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Oturum Bitti'),
        content: Text(
          'Skor: $_score\nDoğru: $_correct  Yanlış: $_wrong\nOrtalama tepki: ${avg}ms',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final text =
                  'Kelimeler oyunu skor: $_score (Doğru: $_correct, Yanlış: $_wrong)';
              await Clipboard.setData(ClipboardData(text: text));
              try {
                Get.toNamed('/chat');
              } catch (_) {}
            },
            child: const Text('Sohbette paylaş'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
    _ending = false;
  }

  List<Map<String, String>> _poolForLevel() {
    if (widget.level == 'ALL') return _WORDS;
    final filtered = _WORDS.where((w) => w['lvl'] == widget.level).toList();
    return filtered.length >= 4 ? filtered : _WORDS;
  }

  void _nextRound() {
    final pool = _poolForLevel();
    final correct = pool[_rnd.nextInt(pool.length)];
    final correctTR = correct['tr']!;
    final used = <String>{correctTR};
    final opts = <String>[correctTR];

    while (opts.length < 4) {
      final candMap = pool[_rnd.nextInt(pool.length)];
      final cand = candMap['tr']!;
      if (!used.contains(cand)) {
        used.add(cand);
        opts.add(cand);
      }
    }
    opts.shuffle(_rnd);

    _current = correct;
    _options = opts;
    _correctIdx = _options.indexOf(correctTR);
    _startAt = DateTime.now();

    _feedback = false;
    _chosenIdx = null;
  }

  Future<void> _pick(int idx) async {
    if (!_running || _paused || _feedback) return;

    final ok = idx == _correctIdx;
    _chosenIdx = idx;
    _feedback = true;

    _score += ok ? 1 : 0;
    ok ? _correct++ : _wrong++;

    final rt = DateTime.now()
        .difference(_startAt ?? DateTime.now())
        .inMilliseconds;
    _rt.add(rt);

    if (!widget.settings.mute) {
      try {
        await SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }
    if (widget.settings.haptics) {
      ok ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    }
    if (ok) _pulse();

    setState(() {}); // feedback renklerini çiz

    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() {
      _nextRound();
    });

    if (_score == 15) {
      _ScoreService.addBadge(
        uid: widget.settings.uid,
        id: 'vocab15',
        title: 'Vocabulary 15 Puan',
      );
    }
  }

  Future<void> _pulse() async {
    setState(() => _celebrate = true);
    await Future.delayed(const Duration(milliseconds: 220));
    if (mounted) setState(() => _celebrate = false);
  }

  Color _optionBorderColor(int i) {
    if (widget.settings.highContrast) return Colors.black;
    if (!_feedback) return _kLightGreen;
    if (i == _correctIdx) return Colors.green;
    if (i == _chosenIdx && i != _correctIdx) return Colors.redAccent;
    return _kLightGreen;
  }

  Color _optionFillColor(int i) {
    if (!_feedback) return Colors.white;
    if (i == _correctIdx) return Colors.green.withOpacity(.10);
    if (i == _chosenIdx && i != _correctIdx)
      return Colors.redAccent.withOpacity(.10);
    return Colors.white;
  }

  Color _optionTextColor(int i) {
    if (!_feedback) return _kGreen;
    if (i == _correctIdx) return Colors.green.shade700;
    if (i == _chosenIdx && i != _correctIdx) return Colors.redAccent.shade700;
    return _kGreen;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, c) {
        final maxW = c.maxWidth;
        final btnW = math.max(140.0, (maxW - 16 * 2 - 12 * 2) / 2);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight - 32),
            child: Column(
              children: [
                _GameCard(
                  child: Column(
                    children: [
                      Text(
                        'Seviye: ${widget.level}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _running
                            ? _current['en']!.toUpperCase()
                            : 'Hazır mısın?',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: _kGreen,
                        ),
                        semanticsLabel: 'Soru',
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: List.generate(
                          4,
                          (i) => Semantics(
                            label: 'Seçenek ${_options[i]}',
                            button: true,
                            child: SizedBox(
                              width: btnW,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _optionFillColor(i),
                                  foregroundColor: _optionTextColor(i),
                                  side: BorderSide(
                                    color: _optionBorderColor(i),
                                    width: 1.4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                                onPressed: (_running && !_paused && !_feedback)
                                    ? () => _pick(i)
                                    : null,
                                child: Text(
                                  _options[i],
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedScale(
                        scale: _celebrate ? 1.2 : 0.0,
                        duration: const Duration(milliseconds: 220),
                        child: const Icon(
                          Icons.emoji_events,
                          color: _kLightGreen,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _StatusRow(
                  score: _score,
                  timeLeft: _timeLeft,
                  running: _running,
                  paused: _paused,
                  onStart: togglePlay,
                  onReset: _reset,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/* ============================== ORTAK WIDGET’LAR ============================= */

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.score,
    required this.timeLeft,
    required this.running,
    required this.paused,
    required this.onStart,
    required this.onReset,
  });

  final int score;
  final int timeLeft;
  final bool running;
  final bool paused;
  final VoidCallback onStart;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, c) {
        final compact = c.maxWidth < 380; // dar ekranlarda 2 satır

        Widget statRowScore() => Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const Icon(Icons.star_rounded, color: _kLightGreen),
            const SizedBox(width: 6),
            FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                'Skor: $score', // 👈 iki nokta sonrası direkt sayı
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _kGreen,
                ),
              ),
            ),
          ],
        );

        Widget statRowTime() => Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Icon(Icons.timer_outlined, color: _kLightGreen),
            const SizedBox(width: 6),
            FittedBox(
              alignment: Alignment.centerRight,
              fit: BoxFit.scaleDown,
              child: Text(
                'Süre: ${timeLeft}s',
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _kGreen,
                ),
              ),
            ),
          ],
        );

        final startBtn = ElevatedButton.icon(
          onPressed: onStart,
          icon: Icon(
            running
                ? (paused ? Icons.play_arrow_rounded : Icons.pause_rounded)
                : Icons.play_arrow_rounded,
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _kGreen,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 12,
              vertical: compact ? 8 : 10,
            ),
          ),
          label: Text(running ? (paused ? 'Devam' : 'Duraklat') : 'Başla'),
        );

        final resetBtn = OutlinedButton.icon(
          onPressed: onReset,
          icon: const Icon(Icons.restart_alt_rounded),
          style: OutlinedButton.styleFrom(
            foregroundColor: _kGreen,
            side: const BorderSide(color: _kGreen, width: 1.2),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 12,
              vertical: compact ? 8 : 10,
            ),
          ),
          label: const Text('Sıfırla'),
        );

        return _GameCard(
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: statRowScore()),
                        const SizedBox(width: 12),
                        Expanded(child: statRowTime()),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [startBtn, resetBtn],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: statRowScore()),
                    Expanded(child: statRowTime()),
                    const SizedBox(width: 8),
                    startBtn,
                    const SizedBox(width: 8),
                    resetBtn,
                  ],
                ),
        );
      },
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}
