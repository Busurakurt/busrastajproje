// lib/auth_utils.dart
import 'package:flutter/foundation.dart'; // kIsWeb
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart' as g;
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'session.dart';
import 'login.dart';

Future<void> signOutAndReset(BuildContext context) async {
  final auth = FirebaseAuth.instance;

  // Açık dialog varsa kapat
  try { if (Get.isDialogOpen == true) Get.back(); } catch (_) {}

  // Google oturumu varsa kapat (mobil)
  try {
    final providers = auth.currentUser?.providerData.map((e) => e.providerId).toList() ?? [];
    if (!kIsWeb && providers.contains('google.com')) {
      final google = g.GoogleSignIn();
      try { await google.signOut(); } catch (_) {}
      try { await google.disconnect(); } catch (_) {}
    }
  } catch (_) {}

  // Firebase'den çık
  try { await auth.signOut(); } catch (_) {}

  // auth == null olmasını bekle (yarışları keser)
  try {
    await auth.authStateChanges().firstWhere((u) => u == null).timeout(const Duration(seconds: 2));
  } catch (_) {}

  // Session temizle
  try {
    // ignore: use_build_context_synchronously
    context.read<Session>().clear();
  } catch (_) {}

  // KÖKTEN tüm stack'i temizle ve LOGIN'e dön (Wrapper yerine)
  try {
    if (Get.isRegistered<GetMaterialController>() || Get.key.currentState != null) {
      Get.offAll(() => const Login(), transition: Transition.fadeIn);
    } else {
      // ignore: use_build_context_synchronously
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Login()),
            (_) => false,
      );
    }
  } catch (_) {}
}
