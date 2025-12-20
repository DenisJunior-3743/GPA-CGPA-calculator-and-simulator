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
    if (!mounted) return;
    _showCoursesDialog(courses);
  }

  Future<void> _deleteSemester(int semesterId) async {
    final should = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete semester'),
        content: const Text('Are you sure you want to delete this semester? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (should != true) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await _vault.deleteSemester(semesterId);
    await _load();
    if (!mounted) return;
    messenger.showSnackBar(const SnackBar(content: Text('Semester deleted.')));
  }

  Future<void> _editSemester(Map<String, dynamic> semester) async {
    // Load existing courses for the semester and allow editing
    final semId = semester['id'] as int;
    final courses = await _vault.getCoursesForSemester(semId);
    if (!mounted) return;
    final editable = courses.map((c) => {
      'id': c['id'],
      'name': c['name'] ?? 'Course',
      'credit_units': c['credit_units'] ?? 2,
      'grade_letter': c['grade_letter'] ?? 'A'
    }).toList();

    bool saved = false;
    await showDialog<void>(
      context: context,
      builder: (c) {
        return StatefulBuilder(builder: (ctx, setStateDialog) {
          final rawWidth = MediaQuery.of(ctx).size.width * 0.92;
          final dialogWidth = rawWidth > 420 ? 420.0 : rawWidth;
          void addCourse() {
            setStateDialog(() => editable.add({'name': 'Course', 'credit_units': 2, 'grade_letter': 'A'}));
          }

          void removeCourseAt(int i) {
            setStateDialog(() => editable.removeAt(i));
          }

          int computeTotalCu() => editable.fold<int>(0, (p, e) => p + (e['credit_units'] as int));

          double computeGpa() {
            const gradePoints = {"A": 5.0, "B+": 4.5, "B": 4.0, "C+": 3.5, "C": 3.0, "D+": 2.5, "D": 2.0, "F": 0.0};
            double points = 0.0;
            int totalCu = 0;
            for (var e in editable) {
              final cu = e['credit_units'] as int;
              final gp = gradePoints[(e['grade_letter'] as String).toUpperCase()] ?? 0.0;
              points += gp * cu;
              totalCu += cu;
            }
            return totalCu > 0 ? (points / totalCu) : 0.0;
          }

          return AlertDialog(
            title: const Text('Edit semester courses'),
            content: SizedBox(
              width: dialogWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: editable.length,
                      itemBuilder: (_, i) {
                        final e = editable[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextFormField(
                                  initialValue: e['name'] as String?,
                                  decoration: const InputDecoration(labelText: 'Course name'),
                                  onChanged: (v) => e['name'] = v,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    SizedBox(
                                      width: 80,
                                      child: DropdownButtonFormField<int>(
                                        initialValue: e['credit_units'] as int,
                                        decoration: const InputDecoration(labelText: 'CU'),
                                        items: [1,2,3,4,5].map((v) => DropdownMenuItem(value: v, child: Text(v.toString()))).toList(),
                                        onChanged: (v) => setStateDialog(() => e['credit_units'] = v ?? e['credit_units']),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 100,
                                      child: DropdownButtonFormField<String>(
                                        initialValue: e['grade_letter'] as String,
                                        decoration: const InputDecoration(labelText: 'Grade'),
                                        items: ['A','B+','B','C+','C','D+','D','F'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                                        onChanged: (v) => setStateDialog(() => e['grade_letter'] = v ?? e['grade_letter']),
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => removeCourseAt(i)),
                                  ],
                                ),
                                const Divider(),
                              ],
                            ),
                          );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total CU: ${computeTotalCu()}'),
                      Text('GPA: ${computeGpa().toStringAsFixed(4)}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: ElevatedButton.icon(onPressed: addCourse, icon: const Icon(Icons.add), label: const Text('Add course')), 
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
              TextButton(onPressed: () async {
                // compute totals and save
                final totalCu = computeTotalCu();
                final gpaVal = computeGpa();
                // capture navigator before async work to avoid using dialog context after await
                final outerNav = Navigator.of(context);
                await _vault.updateSemester(semId, totalCu: totalCu, gpa: double.parse(gpaVal.toStringAsFixed(4)), cgpa: double.parse(gpaVal.toStringAsFixed(4)));
                final courseMaps = editable.map((e) => {'name': e['name'] ?? 'Course', 'credit_units': e['credit_units'], 'grade_letter': e['grade_letter']}).toList();
                await _vault.replaceCoursesForSemester(semId, courseMaps);
                saved = true;
                if (!mounted) return;
                outerNav.pop();
              }, child: const Text('Save')),
            ],
          );
        });
      },
    );
    if (saved) {
      await _load();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(const SnackBar(content: Text('Semester courses updated.')));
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
                  const Text('You are not logged in. Save semesters by registering or logging in.'),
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
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ExpansionTile(
                          title: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Year ${s['academic_year']} • Sem ${s['semester_num']}', style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 4),
                              Text('GPA: ${s['gpa'] ?? '-'} • CU: ${s['total_cu'] ?? '-'} • CGPA: ${s['cgpa'] ?? '-'}', style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(icon: const Icon(Icons.remove_red_eye), onPressed: () => _onSemesterTap(s['id'] as int)),
                              IconButton(icon: const Icon(Icons.edit), onPressed: () => _editSemester(s)),
                              IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _deleteSemester(s['id'] as int)),
                            ],
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('GPA: ${s['gpa'] ?? '-'}'),
                                  const SizedBox(height: 4),
                                  Text('Total CU: ${s['total_cu'] ?? '-'}'),
                                  const SizedBox(height: 4),
                                  Text('CGPA: ${s['cgpa'] ?? '-'}'),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      ElevatedButton.icon(onPressed: () => _onSemesterTap(s['id'] as int), icon: const Icon(Icons.list), label: const Text('View courses')),
                                      const SizedBox(width: 8),
                                    ],
                                  ),
                                ],
                              ),
                            )
                          ],
                        ),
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
