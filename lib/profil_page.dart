// lib/profil_page.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import 'auth_utils.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();

  String _role = 'teacher'; // ✅ varsayılan artık öğrenci değil
  bool _saving = false;
  bool _hydrated = false;
  bool _uploading = false;
  double _uploadProgress = 0.0;
  bool _editMode = false;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _backfillFromAuthIfNeeded(
      Map<String, dynamic> data, User? u) async {
    if (_uid.isEmpty || u == null) return;
    final Map<String, dynamic> toMerge = {};
    bool merge = false;

    String? fs(String k) => (data[k] as String?);
    void putIfEmpty(String key, String? v) {
      if ((fs(key) == null || (fs(key) ?? '').isEmpty) &&
          (v?.isNotEmpty ?? false)) {
        toMerge[key] = v;
        merge = true;
      }
    }

    putIfEmpty('name', u.displayName);
    putIfEmpty('email', u.email);
    putIfEmpty('phone', u.phoneNumber);
    putIfEmpty('photoUrl', u.photoURL);
    if (data['role'] == null) {
      toMerge['role'] = _role;
      merge = true;
    }
    if (data['linkedStudents'] == null) {
      toMerge['linkedStudents'] = <String>[];
      merge = true;
    }
    if (merge) {
      await FirebaseFirestore.instance
          .doc('users/$_uid')
          .set(toMerge, SetOptions(merge: true));
    }
  }

  Future<void> _save(Map<String, dynamic> current) async {
    if (_uid.isEmpty) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.doc('users/$_uid').set({
        'name': _name.text.trim(),
        'role': _role,
        'phone': _phone.text.trim(),
        'email': _email.text.trim(),
      }, SetOptions(merge: true));
      if (!mounted) return;
      setState(() => _editMode = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profil güncellendi')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Kaydedilemedi: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmAndSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (_) => AlertDialog(
        title: const Text('Çıkış yapılsın mı?'),
        content: const Text('Hesabınızdan çıkış yapılacak.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Çıkış Yap')),
        ],
      ),
    );
    if (ok == true) {
      Get.dialog(const Center(child: CircularProgressIndicator()),
          barrierDismissible: false);
      try {
        await signOutAndReset(context);
      } finally {
        if (Get.isDialogOpen ?? false) Get.back();
      }
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    if (_uid.isEmpty) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeriden seç'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() {
      _uploading = true;
      _uploadProgress = 0.0;
    });

    final ref = FirebaseStorage.instance.ref('users/$_uid/profile.jpg');
    final bytes = await picked.readAsBytes();
    final task =
        ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    task.snapshotEvents.listen((s) {
      final total = s.totalBytes == 0 ? 1 : s.totalBytes.toDouble();
      setState(() => _uploadProgress = s.bytesTransferred / total);
    });

    final snap = await task.whenComplete(() {});
    final url = await snap.ref.getDownloadURL();
    await FirebaseFirestore.instance
        .doc('users/$_uid')
        .set({'photoUrl': url}, SetOptions(merge: true));

    if (mounted) {
      setState(() {
        _uploading = false;
        _uploadProgress = 0.0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fotoğraf güncellendi')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    final userDoc = FirebaseFirestore.instance.doc('users/$_uid');

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title:
            const Text('Profil', style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          if (_editMode)
            IconButton(
              tooltip: 'Kaydet',
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
              onPressed: _saving ? null : () => _save(const {}),
            ),
          IconButton(
            tooltip: _editMode ? 'Düzenlemeyi kapat' : 'Düzenle',
            icon:
                Icon(_editMode ? Icons.edit_off_outlined : Icons.edit_outlined),
            onPressed: () => setState(() => _editMode = !_editMode),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userDoc.snapshots(),
        builder: (context, snap) {
          final waiting = snap.connectionState == ConnectionState.waiting;
          final fs = snap.data?.data() ?? <String, dynamic>{};

          _backfillFromAuthIfNeeded(fs, authUser);

          final name = (fs['name'] as String?)?.isNotEmpty == true
              ? (fs['name'] as String)
              : (authUser?.displayName ?? '');
          final email = (fs['email'] as String?)?.isNotEmpty == true
              ? (fs['email'] as String)
              : (authUser?.email ?? '');
          final phone = (fs['phone'] as String?)?.isNotEmpty == true
              ? (fs['phone'] as String)
              : (authUser?.phoneNumber ?? '');
          final photoUrl = (fs['photoUrl'] as String?)?.isNotEmpty == true
              ? (fs['photoUrl'] as String)
              : (authUser?.photoURL ?? '');
          final role = (fs['role'] as String?) ?? _role;
          final linkedStudents =
              (fs['linkedStudents'] as List?)?.cast<String>() ?? <String>[];

          if (!_hydrated) {
            _name.text = name;
            _email.text = email;
            _phone.text = phone;
            _role = role;
            _hydrated = true;
          }

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _Header(
                  name: name.isEmpty ? 'İsimsiz Kullanıcı' : name,
                  roleLabel: _roleLabel(_role),
                  photoUrl: photoUrl,
                  uploading: _uploading,
                  progress: _uploadProgress,
                  onChangePhoto: _uploading ? null : _pickAndUploadPhoto,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _InfoCard(
                    nameController: _name,
                    emailController: _email,
                    phoneController: _phone,
                    roleValue: _role,
                    editMode: _editMode,
                    onRoleChanged: (v) => setState(() => _role = v),
                  ),
                ),
              ),
              if (_role == 'parent')
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: _LinkedStudentsCard(linkedStudents: linkedStudents),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                sliver: SliverToBoxAdapter(
                    child: Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor:
                          Theme.of(context).colorScheme.errorContainer,
                      child: Icon(Icons.logout,
                          size: 18,
                          color:
                              Theme.of(context).colorScheme.onErrorContainer),
                    ),
                    title: const Text('Çıkış Yap'),
                    onTap: () => _confirmAndSignOut(context),
                  ),
                )),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _roleLabel(String role) {
    switch (role) {
      case 'teacher':
        return 'Öğretmen';
      case 'parent':
        return 'Veli';
      default:
        return '';
    }
  }
}

/* --------------------------- UI parçaları --------------------------- */

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.roleLabel,
    required this.photoUrl,
    required this.uploading,
    required this.progress,
    required this.onChangePhoto,
  });

  final String name;
  final String roleLabel;
  final String photoUrl;
  final bool uploading;
  final double progress;
  final VoidCallback? onChangePhoto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      height: 280,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cs.primaryContainer,
            cs.primary.withOpacity(0.85),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -70,
            right: -60,
            child: _blob(220, Colors.white.withOpacity(0.08)),
          ),
          Positioned(
            top: -20,
            left: -40,
            child: _blob(140, Colors.white.withOpacity(0.06)),
          ),
          Align(
            alignment: const Alignment(0, 0.45),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.95),
                      ),
                      child: CircleAvatar(
                        radius: 56,
                        backgroundImage:
                            photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                        child: photoUrl.isEmpty
                            ? const Icon(Icons.person, size: 58)
                            : null,
                      ),
                    ),
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Tooltip(
                        message: 'Fotoğrafı değiştir',
                        child: FloatingActionButton.small(
                          heroTag: 'changePhotoFab',
                          onPressed: onChangePhoto,
                          child: const Icon(Icons.camera_alt_outlined),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(roleLabel,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w500)),
                ),
                if (uploading) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 220,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress == 0 ? null : progress,
                        minHeight: 6,
                        backgroundColor: Colors.white24,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _blob(double size, Color c) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.nameController,
    required this.emailController,
    required this.phoneController,
    required this.roleValue,
    required this.editMode,
    required this.onRoleChanged,
  });

  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final String roleValue;
  final bool editMode;
  final ValueChanged<String> onRoleChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: cs.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('PROFİL BİLGİLERİ'),
            const SizedBox(height: 12),
            _LabeledField(
              title: 'Ad Soyad',
              controller: nameController,
              readOnly: !editMode,
              icon: Icons.badge_outlined,
              hintText: 'Adınızı girin',
            ),
            const SizedBox(height: 12),
            _RolePicker(
              value: roleValue,
              enabled: editMode,
              onChanged: onRoleChanged,
            ),
            const SizedBox(height: 12),
            _LabeledField(
              title: 'Telefon',
              controller: phoneController,
              readOnly: !editMode,
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              hintText: '5xx xxx xx xx',
            ),
            const SizedBox(height: 12),
            _LabeledField(
              title: 'E-posta (hesaptan)',
              controller: emailController,
              readOnly: true,
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              hintText: 'mail@ornek.com',
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme.labelSmall;
    final c = Theme.of(context).colorScheme.onSurface.withOpacity(0.60);
    return Text(
      text.toUpperCase(),
      style: t?.copyWith(
        letterSpacing: 0.6,
        fontWeight: FontWeight.w600,
        color: c,
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.title,
    required this.controller,
    required this.readOnly,
    required this.icon,
    this.keyboardType,
    this.hintText,
  });

  final String title;
  final TextEditingController controller;
  final bool readOnly;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final fill = readOnly
        ? cs.surfaceContainerHighest.withOpacity(0.6)
        : cs.surfaceContainerHighest;
    final borderColor = cs.outlineVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              letterSpacing: .2,
            ),
          ),
        ),
        TextField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: keyboardType,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            isDense: true,
            hintText: hintText,
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
            ),
            prefixIcon: Icon(icon, size: 20, color: cs.onSurfaceVariant),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 44, minHeight: 44),
            filled: true,
            fillColor: fill,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: cs.primary, width: 1.4),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: borderColor),
            ),
          ),
        ),
      ],
    );
  }
}

class _RolePicker extends StatelessWidget {
  const _RolePicker({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // ✅ Öğrenci kaldırıldı
    final items = <String, (IconData, String)>{
      'teacher': (Icons.school_outlined, 'Öğretmen'),
      'parent': (Icons.family_restroom_outlined, 'Veli'),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            'Rol',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              letterSpacing: .2,
            ),
          ),
        ),
        SegmentedButton<String>(
          segments: items.entries.map((e) {
            return ButtonSegment(
              value: e.key,
              icon: Icon(e.value.$1, size: 16),
              label: Text(e.value.$2),
            );
          }).toList(),
          selected: {value},
          onSelectionChanged: enabled ? (s) => onChanged(s.first) : null,
          showSelectedIcon: false,
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            ),
          ),
          multiSelectionEnabled: false,
        ),
      ],
    );
  }
}

class _LinkedStudentsCard extends StatelessWidget {
  const _LinkedStudentsCard({required this.linkedStudents});

  final List<String> linkedStudents;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bağlı Öğrenciler',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (linkedStudents.isEmpty) const Text('Henüz bağlı öğrenci yok.'),
            for (final sid in linkedStudents)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.school_outlined),
                title: Text('Öğrenci ID: $sid'),
              ),
          ],
        ),
      ),
    );
  }
}
