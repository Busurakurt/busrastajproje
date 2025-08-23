// lib/profil_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'auth_utils.dart'; // signOutAndReset(context) burada

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _confirmAndSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Çıkış yapılsın mı?'),
        content: const Text('Hesabınızdan çıkış yapılacak.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (ok == true) {
      // Küçük bir loading göstergesi
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      try {
        await signOutAndReset(context);
        // signOutAndReset içinde Get.offAll(() => Wrapper()) çağrıldığı için
        // loading ve önceki tüm sayfalar otomatik kapanır.
      } catch (e) {
        // Her ihtimale karşı loading'i kapat ve hatayı göster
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
