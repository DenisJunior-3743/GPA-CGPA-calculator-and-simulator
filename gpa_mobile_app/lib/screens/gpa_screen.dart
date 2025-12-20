import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/course.dart';
import '../calculators/gpa_calculator.dart';
import '../providers/auth_provider.dart';
import '../services/vault_manager.dart';

class GpaScreen extends StatefulWidget {
  const GpaScreen({super.key});

  @override
  State<GpaScreen> createState() => _GpaScreenState();
}

class _GpaScreenState extends State<GpaScreen> {
  final List<Course> _courses = [Course(creditUnits: 2, grade: 'A', name: 'Course 1')];
  final _formKey = GlobalKey<FormState>();
  final _numCoursesCtrl = TextEditingController();

  double? _lastGpa;
  final _vault = VaultManager();

  static const List<String> _grades = ['A', 'B+', 'B', 'C+', 'C', 'D+', 'D', 'F'];
  static const List<int> _cus = [1, 2, 3, 4, 5];

  void _addCourse() {
    setState(() {
      _courses.add(Course(creditUnits: 2, grade: 'A', name: 'Course ${_courses.length + 1}'));
    });
  }

  void _setNumberOfCourses() {
    final numCourses = int.tryParse(_numCoursesCtrl.text) ?? -1;
    if (numCourses <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid number of courses.')),
      );
      return;
    }

    setState(() {
      while (_courses.length < numCourses) {
        _addCourse();
      }
      while (_courses.length > numCourses) {
        _courses.removeLast();
      }
    });
  }

  void _resetForm() {
    setState(() {
      _courses.clear();
      _courses.add(Course(creditUnits: 2, grade: 'A', name: 'Course 1'));
      _lastGpa = null;
      _numCoursesCtrl.clear();
      _formKey.currentState?.reset();
    });
  }

  @override
  void dispose() {
    _numCoursesCtrl.dispose();
    super.dispose();
  }

  void _removeCourse(int index) {
    setState(() {
      if (_courses.length > 1) _courses.removeAt(index);
    });
  }

  void _compute() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    try {
      final gpa = computeGpa(_courses);
      setState(() => _lastGpa = gpa);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  int get _totalCu => _courses.fold<int>(0, (p, e) => p + e.creditUnits);

  Future<void> _saveSemester() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    if (!auth.isLoggedIn) {
      final shouldLogin = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Login required'),
          content: const Text('You need to be logged in to save semesters. Would you like to log in now?'),
          actions: [
            TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('No')),
            TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Yes')),
          ],
        ),
      );

      if (shouldLogin == true) {
        if (!mounted) return;
        Navigator.pushNamed(context, '/login');
      } else {
        messenger.showSnackBar(const SnackBar(content: Text('Semester not saved. Login to enable saving.')));
      }

      return;
    }

    final totalCu = _courses.fold<int>(0, (p, e) => p + e.creditUnits);
    final gpa = computeGpa(_courses);
    final cgpa = gpa;
    final courseMaps = _courses.map((c) => {'name': c.name ?? '', 'credit_units': c.creditUnits, 'grade_letter': c.grade}).toList();
    await _vault.saveSemester(auth.userId!, DateTime.now().year, 1, totalCu, gpa, cgpa, courseMaps);

    messenger.showSnackBar(const SnackBar(content: Text('Semester saved.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manual GPA'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Enter your courses below. Use the CU and grade dropdowns. Check your curriculum for correct CUs.', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _numCoursesCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Number of courses', hintText: 'e.g. 5'),
                    onSubmitted: (_) => _setNumberOfCourses(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _setNumberOfCourses, child: const Text('Set')),
                const SizedBox(width: 8),
                TextButton(onPressed: _resetForm, child: const Text('Reset')),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView.separated(
                  itemCount: _courses.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final c = _courses[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: TextFormField(
                              initialValue: c.name,
                              decoration: InputDecoration(labelText: 'Course ${index + 1} name (optional)'),
                              onSaved: (v) => c.name = v?.trim().isEmpty ?? true ? 'Course ${index + 1}' : v!.trim(),
                            ),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: 90,
                            child: DropdownButtonFormField<int>(
                              initialValue: c.creditUnits,
                              items: _cus.map((cu) => DropdownMenuItem(value: cu, child: Text(cu.toString()))).toList(),
                              onChanged: (v) => setState(() => c.creditUnits = v ?? c.creditUnits),
                              onSaved: (v) => c.creditUnits = v ?? c.creditUnits,
                              decoration: const InputDecoration(labelText: 'CU'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 90,
                            child: DropdownButtonFormField<String>(
                              initialValue: c.grade,
                              items: _grades.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                              onChanged: (v) => setState(() => c.grade = v ?? c.grade),
                              onSaved: (v) => c.grade = v ?? c.grade,
                              decoration: const InputDecoration(labelText: 'Grade'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: _courses.length > 1 ? () => _removeCourse(index) : null,
                            tooltip: 'Remove course',
                          )
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Row(
              children: [
                ElevatedButton.icon(onPressed: _addCourse, icon: const Icon(Icons.add), label: const Text('Add course')),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton(onPressed: _compute, child: const Text('Compute GPA'))),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: Text('Total CU: $_totalCu', style: Theme.of(context).textTheme.bodyMedium),
            ),
            const SizedBox(height: 8),
            if (_lastGpa != null)
              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('GPA (5 dps)', style: Theme.of(context).textTheme.bodySmall),
                                Text(_lastGpa!.toStringAsFixed(5), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('GPA (truncated)', style: Theme.of(context).textTheme.bodySmall),
                                Text(truncateDouble(_lastGpa!, 2).toStringAsFixed(2), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(onPressed: _saveSemester, icon: const Icon(Icons.save), label: const Text('Save semester')),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _bottomIcon(Icons.arrow_back, 'Back', () => Navigator.maybePop(context)),
                _bottomIcon(Icons.home, 'Home', () => Navigator.pushReplacementNamed(context, '/')),
                _bottomIcon(Icons.exit_to_app, 'Exit', () => showDialog(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Exit'),
                        content: const Text('Close the app?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.of(c).pop(), child: const Text('Cancel')),
                          TextButton(onPressed: () => SystemNavigator.pop(), child: const Text('OK')),
                        ],
                      ),
                    )),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomIcon(IconData icon, String label, VoidCallback onTap) {
    return Column(
      children: [
        IconButton(onPressed: onTap, icon: Icon(icon, size: 28)),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
