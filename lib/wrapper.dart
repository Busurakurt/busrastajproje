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
import 'role_select_page.dart';

class Wrapper extends StatelessWidget {
  const Wrapper({super.key});

  bool _isEmailPassword(User u) => u.providerData.any((p) => p.providerId == 'password');

  // Get varsa Get.offAll; yoksa root Navigator fallback
  void _goRootToWrapper(BuildContext context) {
    try {
      if (Get.isRegistered<GetMaterialController>() || Get.key.currentState != null) {
        Get.offAll(() => const Wrapper(), transition: Transition.fadeIn);
      } else {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const Wrapper()),
              (_) => false,
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final session = Provider.of<Session>(context, listen: false);

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        // --- Auth yükleniyor
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // --- Auth hatası
        if (authSnap.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Bir şey ters gitti.'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => _goRootToWrapper(context),
                    child: const Text('Tekrar Dene'),
                  ),
                ],
              ),
            ),
          );
        }

        final user = authSnap.data;

        // --- Oturum yok → Login
        if (user == null) return const Login();

        // --- Email/Şifre ve e-posta doğrulanmamışsa → Verify
        if (_isEmailPassword(user) && !user.emailVerified) {
          return const Verify();
        }

        // --- Kullanıcı belgesini dinle
        final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: docRef.snapshots(),
          builder: (context, docSnap) {
            // --- Firestore yükleniyor
            if (docSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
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
                        onPressed: () => _goRootToWrapper(context),
                        child: const Text('Tekrar Dene'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final snap = docSnap.data;
            // Doc yoksa → Rol seçtir
            if (snap == null || !snap.exists) {
              return RoleSelectPage(onCompleted: () => _goRootToWrapper(context));
            }

            final data = snap.data();
            // Doc var ama role alanı yoksa → Rol seçtir
            if (data == null || data['role'] == null) {
              return RoleSelectPage(onCompleted: () => _goRootToWrapper(context));
            }

            // --- Session doldur (post-frame)
            final roleStr = (data['role'] as String?) ?? 'teacher';
            final role = roleStr == 'parent' ? UserRole.parent : UserRole.teacher;
            final parentPhone = data['parentPhone'] as String?;

            WidgetsBinding.instance.addPostFrameCallback((_) {
              try {
                // Eğer apply(...) varsa onu kullan
                (session as dynamic).apply?.call(role: role, parentPhone: parentPhone);
              } catch (_) {
                try {
                  session.setRole(role);
                  session.setParentPhone(parentPhone);
                } catch (_) {}
              }
            });

            // --- Uygulamaya gir
            return const AppShell(initialIndex: 0);
          },
        );
      },
    );
  }
}
