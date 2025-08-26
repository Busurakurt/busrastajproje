// lib/profil_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'auth_utils.dart'; // signOutAndReset(context) burada

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _confirmAndSignOut(BuildContext context) async {
    final rootCtx = context; // root navigator referansı için yakala

    final ok = await showDialog<bool>(
      context: rootCtx,
      useRootNavigator: true,
      builder: (_) => AlertDialog(
        title: const Text('Çıkış yapılsın mı?'),
        content: const Text('Hesabınızdan çıkış yapılacak.'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(rootCtx, rootNavigator: true).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(rootCtx, rootNavigator: true).pop(true),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (ok == true) {
      // Loading’i kök navigator’a aç (nested nav sorunlarını önler)
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );

      try {
        await signOutAndReset(
            context); // içinde loading’i kapatıp Wrapper’a reset atar
      } catch (e) {
        if (Get.isDialogOpen ?? false) Get.back();
        Get.snackbar(
          'Hata',
          e.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profil")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(child: Text("Profil sayfası")),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Çıkış Yap'),
              onTap: () => _confirmAndSignOut(context),
            ),
          ),
        ],
      ),
    );
  }
}
