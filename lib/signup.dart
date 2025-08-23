// lib/signup.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'verifyemail.dart';

class Signup extends StatefulWidget {
  const Signup({super.key});
  @override
  State<Signup> createState() => _SignupState();
}

class _SignupState extends State<Signup> {
  final email = TextEditingController();
  final password = TextEditingController();
  String _role = 'teacher'; // teacher | parent
  final _parentPhoneCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    _parentPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> signup() async {
    setState(() => _loading = true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text.trim(),
      );

      final uid = cred.user!.uid;
      final data = <String, dynamic>{
        'role': _role,
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (_role == 'parent' && _parentPhoneCtrl.text.trim().isNotEmpty) {
        data['parentPhone'] = _parentPhoneCtrl.text.trim();
      }
      await FirebaseFirestore.instance.collection('users').doc(uid).set(data);

      // Email/Şifre için doğrulama maili gönder
      try {
        await cred.user!.sendEmailVerification();
      } catch (_) {}

      Get.offAll(() => const Verify());
    } on FirebaseAuthException catch (e) {
      Get.snackbar('Hata', e.message ?? e.code,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isParent = _role == 'parent';
    return Scaffold(
      appBar: AppBar(title: const Text('Üye Ol')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    hintText: "Email giriniz", labelText: 'E-posta'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                    hintText: "Şifre giriniz", labelText: 'Şifre'),
              ),
              const SizedBox(height: 16),
              const Text('Rol', style: TextStyle(fontWeight: FontWeight.w600)),
              RadioListTile<String>(
                value: 'teacher',
                groupValue: _role,
                onChanged: (v) => setState(() => _role = v!),
                title: const Text('Öğretmen'),
              ),
              RadioListTile<String>(
                value: 'parent',
                groupValue: _role,
                onChanged: (v) => setState(() => _role = v!),
                title: const Text('Veli'),
              ),
              if (isParent) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _parentPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'Veli Telefonu (opsiyonel)'),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : signup,
                  child: const Text("Üye Ol"),
                ),
              ),
            ],
          ),
          if (_loading)
            Container(
              color: Colors.black.withOpacity(0.05),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
