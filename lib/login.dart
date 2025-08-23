// lib/login.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart' as g;
import 'package:cloud_firestore/cloud_firestore.dart';

import 'signup.dart';
import 'forgot.dart';
import 'wrapper.dart';

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool isLoading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  // === YENİ: Kullanıcı dokümanını garanti et ===
  Future<void> _ensureUserDoc() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({'createdAt': FieldValue.serverTimestamp()});
    }
  }

  Future<void> _signInWithEmail() async {
    setState(() => isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text.trim(),
      );

      // GİRİŞ SONRASI → user doc oluştur
      await _ensureUserDoc();

      // Wrapper karar versin (Verify/Login/AppShell)
      Get.offAll(() => const Wrapper());

      Get.snackbar(
        "Başarılı",
        "Giriş yapıldı",
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? e.code);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<UserCredential?> _signInWithGoogle() async {
    setState(() => isLoading = true);
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider()..addScope('email');
        final cred = await FirebaseAuth.instance.signInWithPopup(provider);

        // GİRİŞ SONRASI → user doc oluştur
        await _ensureUserDoc();

        Get.offAll(() => const Wrapper());
        Get.snackbar(
          "Başarılı",
          "Google ile giriş yapıldı",
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
        );
        return cred;
      } else {
        // ANDROID / iOS
        final g.GoogleSignIn google = g.GoogleSignIn(scopes: const ['email']);

        // Eski hesap seçimini sıfırlamak için opsiyonel signOut
        try {
          await google.signOut();
        } catch (_) {}

        final g.GoogleSignInAccount? googleUser = await google.signIn();
        if (googleUser == null) return null; // kullanıcı iptal etti

        final g.GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        final credential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
          accessToken: googleAuth.accessToken,
        );

        final cred =
            await FirebaseAuth.instance.signInWithCredential(credential);

        // GİRİŞ SONRASI → user doc oluştur
        await _ensureUserDoc();

        Get.offAll(() => const Wrapper());
        Get.snackbar(
          "Başarılı",
          "Google ile giriş yapıldı",
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
        );
        return cred;
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Google ile giriş başarısız.');
      return null;
    } catch (e) {
      _showError(e.toString());
      return null;
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showError(String msg) {
    Get.snackbar(
      "Hata",
      msg,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: "E-posta",
                    hintText: "Email giriniz",
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Şifre",
                    hintText: "Şifre giriniz",
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _signInWithEmail,
                    child: const Text("Giriş Yap"),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed:
                        isLoading ? null : () => Get.to(() => const Signup()),
                    child: const Text("Kaydol"),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed:
                        isLoading ? null : () => Get.to(() => const Forgot()),
                    child: const Text("Şifremi Unuttum"),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : _signInWithGoogle,
                    icon: const Icon(Icons.login),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      side: const BorderSide(color: Colors.grey),
                    ),
                    label: const Text("Google ile Giriş"),
                  ),
                ),
              ],
            ),
          ),
          if (isLoading)
            Container(
              color: Colors.black.withOpacity(0.05),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
