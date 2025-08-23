import 'package:flutter/material.dart';
import 'package:stajprojem/chat_page.dart';
import 'package:stajprojem/profil_page.dart';
import 'package:stajprojem/anasayfa_tab.dart';

class AppShell extends StatefulWidget {
  /// 0 = Chat, 1 = Anasayfa, 2 = Profil
  const AppShell({super.key, this.initialIndex = 1}); // ← DEFAULT: HOME
  final int initialIndex;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index; // 0=Chat, 1=Home, 2=Profil

  // Her sekme için ayrı Navigator
  final _navigatorKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  @override
  void initState() {
    super.initState();
    // Dışarıdan gelen değeri UYGULA; aralık dışıysa 1 (Home)
    final i = widget.initialIndex;
    _index = (i >= 0 && i <= 2) ? i : 1;
  }

  Future<bool> _onWillPop() async {
    final currentKey = _navigatorKeys[_index];
    final canPop = currentKey.currentState?.canPop() ?? false;
    if (canPop) {
      currentKey.currentState?.pop();
      return false;
    }
    // Anasayfa dışında isek geri tuşu Anasayfa'ya alsın
    if (_index != 1) {
      setState(() => _index = 1);
      return false;
    }
    return true; // kökten çık
  }

  Widget _buildTabNavigator(int tabIndex) {
    return Offstage(
      offstage: _index != tabIndex,
      child: Navigator(
        key: _navigatorKeys[tabIndex],
        onGenerateRoute: (settings) {
          late Widget page;
          switch (tabIndex) {
            case 0:
              page = const ChatPage();
              break;
            case 1:
              page = const AnasayfaTab(); // ← HOME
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
    // Extra güvenlik: runtime'da da guard et
    if (_index < 0 || _index > 2) _index = 1;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: Stack(
          children: [
            _buildTabNavigator(0),
            _buildTabNavigator(1),
            _buildTabNavigator(2),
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
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}
