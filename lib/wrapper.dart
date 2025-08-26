// lib/wrapper.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'app_shell.dart';
import 'login.dart';
import 'verifyemail.dart';
import 'session.dart';
import 'role_select_page.dart'; // Rol seçtirme ekranı

class Wrapper extends StatelessWidget {
  const Wrapper({super.key});

  bool _isEmailPassword(User u) =>
      u.providerData.any((p) => p.providerId == 'password');

  @override
  Widget build(BuildContext context) {
    final session = Provider.of<Session>(context, listen: false);

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        // --- Auth yükleniyor
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // --- Beklenmedik auth hatası
        if (authSnap.hasError) {
          return const Scaffold(
            body: Center(child: Text('Bir şey ters gitti.')),
          );
        }

        final user = authSnap.data;

        // --- Oturum yok → Login
        if (user == null) return const Login();

        // --- Email/Şifre ve e-posta doğrulanmamışsa → Verify
        if (_isEmailPassword(user) && !user.emailVerified) {
          return const Verify();
        }

        // --- Kullanıcı belgesini oku
        final docRef =
            FirebaseFirestore.instance.collection('users').doc(user.uid);

        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: docRef.get(),
          builder: (context, docSnap) {
            // --- Firestore yükleniyor
            if (docSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            // --- Firestore hatası (rules vs.)
            if (docSnap.hasError) {
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Kullanıcı bilgisi alınamadı.'),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => Get.offAll(() => const Wrapper()),
                        child: const Text('Tekrar Dene'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final snap = docSnap.data;
            if (snap == null || !snap.exists) {
              // Doc yoksa → Rol seçtir
              return RoleSelectPage(
                onCompleted: () => Get.offAll(() => const Wrapper()),
              );
            }

            final data = snap.data();
            // --- Doc var ama role alanı yoksa → Rol seçtir
            if (data == null || data['role'] == null) {
              return RoleSelectPage(
                onCompleted: () => Get.offAll(() => const Wrapper()),
              );
            }

            // --- Session doldur
            final roleStr = (data['role'] as String?) ?? 'teacher';
            final role =
                roleStr == 'parent' ? UserRole.parent : UserRole.teacher;
            final parentPhone = data['parentPhone'] as String?;

            try {
              // Projendeki Session yapına göre uygula:
              // varsa apply(...) kullan, yoksa setRole/setParentPhone çağır.
              // Aşağıdaki ikisinden biri sende mevcut olmalı.
              // ignore: unnecessary_statements
              (session as dynamic)
                  .apply
                  ?.call(role: role, parentPhone: parentPhone);
              // Eğer apply yoksa:
              // session.setRole(role);
              // session.setParentPhone(parentPhone);
            } catch (_) {
              // apply yoksa sessizce geç
              try {
                session.setRole(role);
                session.setParentPhone(parentPhone);
              } catch (_) {}
            }

            // --- Uygulamaya gir
            return const AppShell(initialIndex: 1);
          },
        );
      },
    );
  }
}
