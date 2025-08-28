/*import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'data/models.dart';
import 'data/school_data_service.dart';

class ProfilePage extends StatefulWidget {
  final String uid;
  final SchoolDataService service;
  const ProfilePage({super.key, required this.uid, required this.service});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _photoUrl = TextEditingController();
  String _role = 'student';
  bool _saving = false;

  Future<void> _save(ProfileData current) async {
    setState(() => _saving = true);
    try {
      final p = ProfileData(
        uid: widget.uid,
        name: _name.text.trim(),
        role: _role,
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        photoUrl: _photoUrl.text.trim(),
        linkedStudents: current.linkedStudents,
      );
      await widget.service.updateProfile(widget.uid, p);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil güncellendi')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kaydedilemedi: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.doc('users/${widget.uid}').snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data?.data() ?? {};
          final current = ProfileData.from(widget.uid, data);

          _name.text = current.name;
          _phone.text = current.phone;
          _email.text = current.email;
          _photoUrl.text = current.photoUrl;
          _role = current.role;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundImage: (current.photoUrl.isNotEmpty) ? NetworkImage(current.photoUrl) : null,
                      child: (current.photoUrl.isEmpty) ? const Icon(Icons.person, size: 48) : null,
                    ),
                    const SizedBox(height: 12),
                    Text(current.name.isEmpty ? 'İsimsiz Kullanıcı' : current.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Chip(label: Text(_roleLabel(current.role))),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(controller: _name, decoration: const InputDecoration(labelText: 'Ad Soyad', prefixIcon: Icon(Icons.badge_outlined))),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _role,
                        items: const [
                          DropdownMenuItem(value: 'teacher', child: Text('Öğretmen')),
                          DropdownMenuItem(value: 'student', child: Text('Öğrenci')),
                          DropdownMenuItem(value: 'parent', child: Text('Veli')),
                        ],
                        onChanged: (v) => setState(() => _role = v ?? 'student'),
                        decoration: const InputDecoration(labelText: 'Rol', prefixIcon: Icon(Icons.verified_user_outlined)),
                      ),
                      const SizedBox(height: 12),
                      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telefon', prefixIcon: Icon(Icons.phone_outlined))),
                      const SizedBox(height: 12),
                      TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta', prefixIcon: Icon(Icons.mail_outline))),
                      const SizedBox(height: 12),
                      TextField(controller: _photoUrl, decoration: const InputDecoration(labelText: 'Fotoğraf URL', prefixIcon: Icon(Icons.link_outlined))),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : () => _save(current),
                          icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_outlined),
                          label: const Text('Kaydet'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (current.role == 'parent') Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Bağlı Öğrenciler', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      if (current.linkedStudents.isEmpty)
                        const Text('Henüz bağlı öğrenci yok.'),
                      for (final sid in current.linkedStudents)
                        ListTile(leading: const Icon(Icons.school_outlined), title: Text('Öğrenci ID: $sid')),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _roleLabel(String role) {
    switch (role) {
      case 'teacher': return 'Öğretmen';
      case 'parent': return 'Veli';
      default: return 'Öğrenci';
    }
  }
}*/
