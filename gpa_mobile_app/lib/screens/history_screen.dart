import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/vault_manager.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _vault = VaultManager();
  List<Map<String, dynamic>> _semesters = [];
  bool _loading = false;

  Future<void> _load() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn) return;
    setState(() => _loading = true);
    final sems = await _vault.getSemestersForUser(auth.userId!);
    if (!mounted) return;
    setState(() {
      _semesters = sems;
      _loading = false;
    });
  }

  void _showCoursesDialog(List<Map<String, dynamic>> courses) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Courses'),
        content: SizedBox(
          width: 300,
          child: ListView.builder(
            itemCount: courses.length,
            shrinkWrap: true,
            itemBuilder: (_, i) => ListTile(
              title: Text(courses[i]['name'] ?? 'Course'),
              subtitle: Text('CU: ${courses[i]['credit_units']} • Grade: ${courses[i]['grade_letter']}'),
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(c).pop(), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _onSemesterTap(int semesterId) async {
    final courses = await _vault.getCoursesForSemester(semesterId);
    if (mounted) {
      _showCoursesDialog(courses);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            if (!auth.isLoggedIn)
              Column(
                children: [
                  const Text('You are not logged in. Save semesters by registering or continuing as guest.'),
                  const SizedBox(height: 8),
                  ElevatedButton(onPressed: () => Navigator.pushNamed(context, '/login'), child: const Text('Login / Register')),
                ],
              ),
            if (auth.isLoggedIn) ...[
              if (_loading) const CircularProgressIndicator(),
              if (!_loading && _semesters.isEmpty) const Text('No semesters saved yet.'),
              if (!_loading && _semesters.isNotEmpty)
                Expanded(
                  child: ListView.builder(
                    itemCount: _semesters.length,
                    itemBuilder: (context, idx) {
                      final s = _semesters[idx];
                      return ListTile(
                        title: Text('Year ${s['academic_year']} • Sem ${s['semester_num']}'),
                        subtitle: Text('GPA: ${s['gpa']} • CU: ${s['total_cu']} • CGPA: ${s['cgpa']}'),
                        onTap: () => _onSemesterTap(s['id'] as int),
                      );
                    },
                  ),
                )
            ]
          ],
        ),
      ),
    );
  }
}
