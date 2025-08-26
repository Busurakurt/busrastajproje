import 'package:flutter/material.dart';
import 'package:stajprojem/student.dart'; // UI Student
import 'package:stajprojem/student_detail_page.dart';
import 'data/school_data_service.dart'; // artık alias yok

class StudentListPage extends StatefulWidget {
  const StudentListPage({super.key, required this.service});
  final SchoolDataService service;

  @override
  State<StudentListPage> createState() => _StudentListPageState();
}

class _StudentListPageState extends State<StudentListPage> {
  String _query = "";
  String _sort = "name_asc";

  List<Student> _applyFilterAndSort(List<Student> all) {
    var list = all.where((s) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.studentNo.toLowerCase().contains(q) ||
          s.className.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case "name_asc":
        list.sort((a, b) => a.name.compareTo(b.name));
        break;
      case "name_desc":
        list.sort((a, b) => b.name.compareTo(a.name));
        break;
      case "no_asc":
        list.sort((a, b) => a.studentNo.compareTo(b.studentNo));
        break;
      case "no_desc":
        list.sort((a, b) => b.studentNo.compareTo(a.studentNo));
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: const Color(0xFF78A76D),
        title: Column(
          children: [
            const Text("Öğrenci Listesi",
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text("Sınıf: ${widget.service.classId}",
                style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: "name_asc", child: Text("Ada göre (A→Z)")),
              PopupMenuItem(value: "name_desc", child: Text("Ada göre (Z→A)")),
              PopupMenuItem(value: "no_asc", child: Text("Numara (Artan)")),
              PopupMenuItem(value: "no_desc", child: Text("Numara (Azalan)")),
            ],
          )
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: "İsim / numara / sınıf...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Student>>(
              stream: widget.service
                  .studentsStream(), // doğrudan UI Student geliyor
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Hata: ${snap.error}',
                          textAlign: TextAlign.center),
                    ),
                  );
                }
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final all = snap.data ?? const <Student>[];
                final filtered = _applyFilterAndSort(all);

                if (filtered.isEmpty) {
                  return const Center(child: Text("Öğrenci yok."));
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final s = filtered[i];
                    final heroTag = "student-avatar-${s.id}";
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 16),
                        leading: Hero(
                          tag: heroTag,
                          child: CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.deepPurple.shade200,
                            child: Text(
                              s.name.isNotEmpty ? s.name[0] : '?',
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        title: Text(s.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text("${s.className} • No: ${s.studentNo}"),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudentDetailPage(student: s, heroTag: heroTag, service: widget.service),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
