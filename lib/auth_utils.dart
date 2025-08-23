// lib/auth_utils.dart
import 'package:flutter/foundation.dart'; // kIsWeb
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart' as g;
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'session.dart';
import 'wrapper.dart';

Future<void> signOutAndReset(BuildContext context) async {
  final auth = FirebaseAuth.instance;

  // Eğer mobilde Google ile girildiyse, GoogleSignIn'den de çık
  final providers =
      auth.currentUser?.providerData.map((e) => e.providerId).toList() ?? [];
  if (!kIsWeb && providers.contains('google.com')) {
    final google = g.GoogleSignIn();
    try {
      await google.signOut();
    } catch (_) {}
    try {
      await google.disconnect();
    } catch (_) {}
  }

  // Firebase'den çık
  await auth.signOut();

  // (opsiyonel) Session temizle
  try {
    context.read<Session>().clear();
  } catch (_) {}

  // Tüm rotaları sil ve Wrapper'ı köke koy
  Get.offAll(() => const Wrapper());
}
