import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'package:stajprojem/session.dart';
import 'package:stajprojem/wrapper.dart';

// Not: MyScrollBehavior sınıfı anasayfa_tab.dart içinde tanımlı.
// Oradaki dosya importlu olduğu sürece burada kullanabilirsin.
import 'package:stajprojem/anasayfa_tab.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options:
        DefaultFirebaseOptions.currentPlatform, // Bu satır kesinlikle olmalı!
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => Session(initialRole: UserRole.teacher), // DEMO: öğretmen
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Flutter Demo',
      debugShowCheckedModeBanner: false,
      scrollBehavior: MyScrollBehavior(),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const Wrapper(),
    );
  }
}
