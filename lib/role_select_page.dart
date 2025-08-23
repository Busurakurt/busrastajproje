import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class RoleSelectPage extends StatefulWidget {
  final VoidCallback? onCompleted;
  const RoleSelectPage({super.key, this.onCompleted});

  @override
  State<RoleSelectPage> createState() => _RoleSelectPageState();
}

class _RoleSelectPageState extends State<RoleSelectPage> {
  String _role = 'teacher'; // 'teacher' | 'parent'
  final _parentPhoneCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _parentPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      Get.snackbar('Hata', 'Oturum bulunamadı.');
      return;
    }
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        'role': _role,
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (_role == 'parent' && _parentPhoneCtrl.text.trim().isNotEmpty) {
        data['parentPhone'] = _parentPhoneCtrl.text.trim();
      }
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
            data,
            SetOptions(merge: true),
          );
      Get.snackbar('Kaydedildi', 'Rolünüz kaydedildi.',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16));
      widget.onCompleted?.call();
    } catch (e) {
      Get.snackbar('Hata', e.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isParent = _role == 'parent';
    return Scaffold(
      appBar: AppBar(title: const Text('Rol Seçimi')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Lütfen rolünüzü seçin:',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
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
                  onPressed: _saving ? null : _save,
                  child: const Text('Kaydet ve Devam Et'),
                ),
              ),
            ],
          ),
          if (_saving)
            Container(
              color: Colors.black.withOpacity(0.05),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
