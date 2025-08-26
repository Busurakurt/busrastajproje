// lib/app_shell.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:stajprojem/chat_page.dart';
import 'package:stajprojem/profil_page.dart';
import 'package:stajprojem/anasayfa_tab.dart';
import 'data/school_data_service.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialIndex = 1});
  final int initialIndex;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index;
  final _navigatorKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  @override
  void initState() {
    super.initState();
    _index = (widget.initialIndex >= 0 && widget.initialIndex <= 2)
        ? widget.initialIndex
        : 1;
  }

  Future<({String classId, bool isTeacher})> _loadUser() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final snap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final data = snap.data() ?? {};
    final classId = (data['classId'] ?? '') as String;
    final role = (data['role'] ?? 'teacher') as String;
    if (classId.isEmpty) {
      throw Exception('Firestore /users/$uid içinde classId boş.');
    }
    return (classId: classId, isTeacher: role == 'teacher');
  }

  Future<bool> _onWillPop() async {
    final currentKey = _navigatorKeys[_index];
    final canPop = currentKey.currentState?.canPop() ?? false;
    if (canPop) {
      currentKey.currentState?.pop();
      return false;
    }
    if (_index != 1) {
      setState(() => _index = 1);
      return false;
    }
    return true;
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
            case 0:
              page = ChatPage(service: service);
              break;
            case 1:
              page = AnasayfaTab(
                  service: service, isTeacher: isTeacher); // ⬅️ güncellendi
              break;
            case 2:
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
    if (_index < 0 || _index > 2) _index = 1;
    return FutureBuilder<({String classId, bool isTeacher})>(
      future: _loadUser(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (!snap.hasData) {
          return Scaffold(body: Center(child: Text('Hata: ${snap.error}')));
        }
        final service = SchoolDataService(classId: snap.data!.classId);
        final isTeacher = snap.data!.isTeacher;

        return WillPopScope(
          onWillPop: _onWillPop,
          child: Scaffold(
            body: Stack(
              children: [
                _buildTabNavigator(0, service, isTeacher),
                _buildTabNavigator(1, service, isTeacher),
                _buildTabNavigator(2, service, isTeacher),
              ],
            ),
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: _index,
              onTap: (i) {
                if (i == _index) {
                  _navigatorKeys[i].currentState?.popUntil((r) => r.isFirst);
                } else {
                  setState(() => _index = i);
                }
              },
              selectedItemColor: Colors.orange,
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
                BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
                BottomNavigationBarItem(
                    icon: Icon(Icons.person), label: 'Profil'),
              ],
            ),
          ),
        );
      },
    );
  }
}
