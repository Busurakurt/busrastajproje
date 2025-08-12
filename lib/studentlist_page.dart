import 'package:flutter/material.dart';
import 'package:stajprojem/student_detail_page.dart';

// DEMO: Burayı gerçek profil durumuna göre yönet
const bool kCurrentRoleIsTeacher = true;

class Student {
  final String id;
  final String name;
  final String studentNo;
  final String className;
  final String parentName;
  final String parentPhone;
  final String email;
  final double attendancePercent;
  final String? photoUrl;

  const Student({
    required this.id,
    required this.name,
    required this.studentNo,
    required this.className,
    required this.parentName,
    required this.parentPhone,
    required this.email,
    required this.attendancePercent,
    this.photoUrl,
  });
}

class StudentListPage extends StatefulWidget {
  const StudentListPage({super.key});

  @override
  State<StudentListPage> createState() => _StudentListPageState();
}

class _StudentListPageState extends State<StudentListPage> {
  late List<Student> _all;
  late List<Student> _filtered;
  String _query = "";
  String _sort = "name_asc";

  @override
  void initState() {
    super.initState();
    _all = _mockStudents;
    _filtered = List.of(_all);
  }

  void _applyFilterAndSort() {
    List<Student> list = _all.where((s) {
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

    setState(() => _filtered = list);
  }

  Future<void> _fakeRefresh() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Liste güncel.")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Öğrenci Listesi"),
        actions: [
          PopupMenuButton<String>(
            initialValue: _sort,
            onSelected: (v) {
              _sort = v;
              _applyFilterAndSort();
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: "name_asc", child: Text("Ada göre (A→Z)")),
              PopupMenuItem(value: "name_desc", child: Text("Ada göre (Z→A)")),
              PopupMenuItem(
                  value: "no_asc", child: Text("Numaraya göre (Artan)")),
              PopupMenuItem(
                  value: "no_desc", child: Text("Numaraya göre (Azalan)")),
            ],
            icon: const Icon(Icons.sort),
            tooltip: "Sırala",
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: "İsim, numara veya sınıf...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
              ),
              onChanged: (val) {
                _query = val;
                _applyFilterAndSort();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Text("Toplam: ${_filtered.length} öğrenci",
                    style: TextStyle(color: Colors.grey.shade700)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fakeRefresh,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: _filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final s = _filtered[i];
                  final heroTag = "student-avatar-${s.id}";
                  return Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: Hero(
                        tag: heroTag,
                        child: CircleAvatar(
                          backgroundColor: Colors.orange.shade100,
                          child: Text(
                            s.name.isNotEmpty ? s.name[0] : "?",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      title: Text(s.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text("${s.className}  •  No: ${s.studentNo}"),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StudentDetailPage(
                              student: s,
                              heroTag: heroTag,
                              isTeacher: kCurrentRoleIsTeacher, // 🔸 kritik
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Mock veri
const List<Student> _mockStudents = [
  Student(
    id: "1",
    name: "Ege Kara",
    studentNo: "1001",
    className: "4/A",
    parentName: "Mert Kara",
    parentPhone: "0555 111 22 33",
    email: "ege.kara@okul.edu.tr",
    attendancePercent: 0.96,
  ),
  Student(
    id: "2",
    name: "Zeynep Yıldız",
    studentNo: "1002",
    className: "4/A",
    parentName: "Elif Yıldız",
    parentPhone: "0555 222 33 44",
    email: "zeynep.yildiz@okul.edu.tr",
    attendancePercent: 0.91,
  ),
  Student(
    id: "3",
    name: "Arda Demir",
    studentNo: "1003",
    className: "4/A",
    parentName: "Hakan Demir",
    parentPhone: "0555 333 44 55",
    email: "arda.demir@okul.edu.tr",
    attendancePercent: 0.88,
  ),
  Student(
    id: "4",
    name: "Defne Çelik",
    studentNo: "1004",
    className: "4/A",
    parentName: "Aylin Çelik",
    parentPhone: "0555 444 55 66",
    email: "defne.celik@okul.edu.tr",
    attendancePercent: 0.98,
  ),
];
