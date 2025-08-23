import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:stajprojem/anasayfa_tab.dart';
import 'package:stajprojem/app_shell.dart';
import 'package:stajprojem/signup.dart';
import 'package:stajprojem/wrapper.dart';
import 'firebase_options.dart';
import 'package:provider/provider.dart';
import 'package:stajprojem/session.dart';
import 'package:stajprojem/app_theme.dart';
import 'package:get/get.dart';
import 'login.dart';
import 'splash_gate.dart';
import 'firebase_options.dart';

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

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      scrollBehavior: MyScrollBehavior(),
      home: const Wrapper(),
    );
  }
}
