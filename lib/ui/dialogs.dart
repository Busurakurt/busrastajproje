
import 'package:flutter/material.dart';
import '../data/school_data_service.dart';

Future<void> showAnnouncementDialog(BuildContext parent, SchoolDataService service) async {
  final ctrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final ok = await showDialog<bool>(
    context: parent,
    barrierDismissible: false,
    builder: (dialogCtx) => AlertDialog(
      title: const Text('Duyuru Ekle'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Metin'),
          validator: (v)=> (v==null || v.trim().isEmpty) ? 'Boş olamaz' : null,
        ),
      ),
      actions: [
        TextButton(onPressed: ()=> Navigator.of(dialogCtx).pop(false), child: const Text('Vazgeç')),
        FilledButton(
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            await service.addAnnouncement(ctrl.text.trim());
            if (parent.mounted) Navigator.of(dialogCtx).pop(true);
          },
          child: const Text('Kaydet'),
        )
      ],
    ),
  );
  ctrl.dispose();
  if (ok == true && parent.mounted) {
    ScaffoldMessenger.of(parent).showSnackBar(const SnackBar(content: Text('Duyuru eklendi')));
  }
}

Future<void> showHomeworkDialog(BuildContext parent, SchoolDataService service) async {
  final title = TextEditingController();
  final desc = TextEditingController();
  DateTime? due;
  final formKey = GlobalKey<FormState>();

  final ok = await showDialog<bool>(
    context: parent,
    barrierDismissible: false,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Ödev Ekle'),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Başlık'), validator: (v)=> (v==null||v.trim().isEmpty)?'Gerekli':null),
            const SizedBox(height: 8),
            TextFormField(controller: desc, maxLines: 2, decoration: const InputDecoration(labelText: 'Açıklama')),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.schedule, size: 18), const SizedBox(width: 8),
              Text(due==null ? 'Teslim tarihi seç' : '${due!.day}.${due!.month}.${due!.year}'),
              const Spacer(),
              TextButton(onPressed: () async {
                final p = await showDatePicker(context: ctx, initialDate: DateTime.now().add(const Duration(days: 1)), firstDate: DateTime(2020), lastDate: DateTime(2030));
                if (p!=null) setS(()=> due = p);
              }, child: const Text('Tarih Seç'))
            ])
          ]),
        ),
        actions: [
          TextButton(onPressed: ()=> Navigator.of(dialogCtx).pop(false), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate() || due==null) return;
              await service.addHomework(title: title.text.trim(), description: desc.text.trim(), dueDate: due!);
              if (parent.mounted) Navigator.of(dialogCtx).pop(true);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ),
  );

  title.dispose(); desc.dispose();
  if (ok == true && parent.mounted) {
    ScaffoldMessenger.of(parent).showSnackBar(const SnackBar(content: Text('Ödev eklendi')));
  }
}
