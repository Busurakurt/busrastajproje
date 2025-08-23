import 'package:flutter/material.dart';
import 'package:stajprojem/student.dart';
import 'package:stajprojem/student_detail_page.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: const Color(0xFF78A76D),
        title: const Text(
          "Öğrenci Listesi",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (v) {
              _sort = v;
              _applyFilterAndSort();
            },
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
              onChanged: (v) {
                _query = v;
                _applyFilterAndSort();
              },
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: _filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final s = _filtered[i];
                final heroTag = "student-avatar-${s.id}";
                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    leading: Hero(
                      tag: heroTag,
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.deepPurple.shade200,
                        child: Text(
                          s.name[0],
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    title: Text(
                      s.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text("${s.className} • No: ${s.studentNo}"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StudentDetailPage(
                            student: s,
                            heroTag: heroTag,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Demo veriler
const List<Student> _mockStudents = [
  Student(
    id: "1",
    name: "Nezir Arslan",
    studentNo: "1001",
    className: "4/A",
    parentName: "Halil Arslan",
    parentPhone: "0555 111 22 33",
    email: "nezirarslan@okul.edu.tr",
    attendancePercent: 0.96,
  ),
  Student(
    id: "2",
    name: "Büşra Kurt",
    studentNo: "1002",
    className: "4/A",
    parentName: "Nesimi Kurt",
    parentPhone: "0555 222 33 44",
    email: "busra.kurt@okul.edu.tr",
    attendancePercent: 0.91,
  ),
  Student(
    id: "3",
    name: "Mete Bağrıaçık",
    studentNo: "1003",
    className: "4/A",
    parentName: "Zehra Bağrıaçık",
    parentPhone: "0555 333 44 55",
    email: "mete.bagriacik@okul.edu.tr",
    attendancePercent: 0.88,
  ),
  Student(
    id: "4",
    name: "Deniz Barlas Arslan",
    studentNo: "1004",
    className: "4/A",
    parentName: "Hamide Arslan",
    parentPhone: "0555 444 55 66",
    email: "deniz.barlas@okul.edu.tr",
    attendancePercent: 0.98,
  ),
];
