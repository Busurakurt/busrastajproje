// lib/app_shell.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:stajprojem/anasayfa_tab.dart';
import 'package:stajprojem/chat_page.dart';
import 'package:stajprojem/data/school_data_service.dart';
import 'package:stajprojem/profil_page.dart';

const _kActive = Color(0xFF78A76D); // yeşil
const _kInactive = Colors.black45;

/// Record yerine küçük bir model kullanalım
class _UserInfo {
  final String classId;
  final bool isTeacher;
  const _UserInfo({required this.classId, required this.isTeacher});
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialIndex = 0});
  final int initialIndex;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index;

  final _navigatorKeys = <GlobalKey<NavigatorState>>[
    GlobalKey<NavigatorState>(), // 0: Home
    GlobalKey<NavigatorState>(), // 1: Chat
    GlobalKey<NavigatorState>(), // 2: Profile
  ];

  @override
  void initState() {
    super.initState();
    _index = (widget.initialIndex >= 0 && widget.initialIndex <= 2)
        ? widget.initialIndex
        : 0;
  }

  Future<_UserInfo> _loadUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Kullanıcı oturumu yok (currentUser == null).');
    }
    final uid = user.uid;

    final snap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (!snap.exists) {
      throw Exception('/users/$uid bulunamadı.');
    }
    final data = snap.data() ?? {};

    final classIdAny = data['classId'];
    final roleAny = data['role'];

    final classId = (classIdAny is String) ? classIdAny.trim() : '';
    final role = (roleAny is String) ? roleAny.trim() : 'teacher';

    if (classId.isEmpty) {
      throw Exception('/users/$uid içinde classId boş.');
    }

    return _UserInfo(classId: classId, isTeacher: role == 'teacher');
  }

  Future<bool> _onWillPop() async {
    final currentKey = _navigatorKeys[_index];
    final canPop = currentKey.currentState?.canPop() ?? false;

    if (canPop) {
      currentKey.currentState?.pop();
      return false;
    }

    // Kökteysek ve seçili sekme Home değilse Home’a dön
    if (_index != 0) {
      setState(() => _index = 0);
      return false;
    }
    return true; // Home kökünde geri: uygulamadan çık
  }

  Widget _buildTabNavigator(
      int tabIndex, SchoolDataService service, bool isTeacher) {
    return Offstage(
      offstage: _index != tabIndex,
      child: Navigator(
        key: _navigatorKeys[tabIndex],
        onGenerateRoute: (_) {
          late Widget page;
          switch (tabIndex) {
            case 0: // Anasayfa
              page = AnasayfaTab(service: service, isTeacher: isTeacher);
              break;
            case 1: // Sohbet
              page = ChatPage(
                service: service,
                onBackToHome: () => setState(() => _index = 0),
              );
              break;
            case 2: // Profil
            default:
              page = const ProfilePage();
              break;
          }
          return MaterialPageRoute(builder: (_) => page);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_index < 0 || _index > 2) _index = 0;

    return FutureBuilder<_UserInfo>(
      future: _loadUser(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError || !snap.hasData) {
          return Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: Text(
                'Hata: ${snap.error ?? "Bilinmeyen hata"}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final userInfo = snap.data!;
        final service = SchoolDataService(classId: userInfo.classId);
        final isTeacher = userInfo.isTeacher;

        return WillPopScope(
          onWillPop: _onWillPop,
          child: Scaffold(
            backgroundColor: Colors.white,
            body: Stack(
              children: [
                _buildTabNavigator(0, service, isTeacher), // Anasayfa
                _buildTabNavigator(1, service, isTeacher), // Sohbet
                _buildTabNavigator(2, service, isTeacher), // Profil
              ],
            ),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: BottomNavigationBar(
                backgroundColor: Colors.white,
                elevation: 0,
                type: BottomNavigationBarType.fixed,
                selectedItemColor: _kActive,
                unselectedItemColor: _kInactive,
                showUnselectedLabels: true,
                currentIndex: _index,
                onTap: (i) {
                  if (i == _index) {
                    _navigatorKeys[i].currentState?.popUntil((r) => r.isFirst);
                  } else {
                    setState(() => _index = i);
                  }
                },
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home_outlined),
                    activeIcon: Icon(Icons.home),
                    label: 'Anasayfa',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.chat_bubble_outline),
                    activeIcon: Icon(Icons.chat_bubble),
                    label: 'Sohbet',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.person_outline),
                    activeIcon: Icon(Icons.person),
                    label: 'Profil',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
