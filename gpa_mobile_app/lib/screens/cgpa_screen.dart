import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/vault_manager.dart';

class CgpaScreen extends StatefulWidget {
  const CgpaScreen({super.key});

  @override
  State<CgpaScreen> createState() => _CgpaScreenState();
}

class _CgpaScreenState extends State<CgpaScreen> {
  int _mode = 0;
  int _academicYear = 1;
  int _academicSemester = 1;
  final List<TextEditingController> _semesterGpaCtrls = [];
  final List<TextEditingController> _semesterCuCtrls = [];
  int _semesterEntryIndex = 0;
  final List<List<Map<String, dynamic>>> _semesters = [];
  int _selectedYear = 1;
  int _selectedSemester = 1;
  bool _initialized = false;
  bool _computed = false;
  String _newCgpaFull5 = '';
  String _newCgpaTrunc2 = '';
  final _vault = VaultManager();
  final ScrollController _scrollController = ScrollController();

  Future<void> _loadFromVault() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final bool isLoggedIn = auth.isLoggedIn;
    final int? userId = auth.userId;
    if (!isLoggedIn || userId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please login to load from vault.')));
      return;
    }
    final sems = await _vault.getSemestersForUser(userId);
    if (sems.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No semesters found in vault.')));
      return;
    }
    final loaded = <List<Map<String, dynamic>>>[];
    for (final sem in sems) {
      final courses = await _vault.getCoursesForSemester(sem['id']);
      loaded.add(courses.map((c) => {'cu': c['credit_units'], 'grade': c['grade_letter']}).toList());
    }
    if (!mounted) return;
    setState(() {
      _semesters.clear();
      _semesters.addAll(loaded);
      _initialized = true;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Loaded from vault.')));
  }

  Future<void> _onLoadFromVaultPressed() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.isLoggedIn) {
      await _loadFromVault();
      return;
    }
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Login required'),
        content: const Text('Loading saved semesters requires you to login. Would you like to login now?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Yes')),
        ],
      ),
    );
    if (proceed == true) {
      if (!mounted) return;
      Navigator.pushNamed(context, '/login');
    }
  }

  Future<void> _addSemesterDetail() async {
    // Decide where to insert the new semester.
    // If we already have semesters loaded, append to the end so new semesters
    // are always added after existing saved data. Otherwise compute target
    // based on the selected academic year/semester.
    int insertedIndex = -1;
    if (_semesters.isNotEmpty) {
      setState(() {
        _semesters.add([{'cu': 2, 'grade': 'A'}]);
        _initialized = true;
      });
      insertedIndex = _semesters.length - 1;
    } else {
      // Compute target index based on selected year/semester (0-based)
      final targetIndex = ((_selectedYear - 1) * 2 + _selectedSemester) - 1;
      setState(() {
        if (targetIndex < 0) {
          _semesters.add([]);
          insertedIndex = 0;
          _initialized = true;
          return;
        }

        if (_semesters.length > targetIndex) {
          // Insert at the desired position
          _semesters.insert(targetIndex, [{'cu': 2, 'grade': 'A'}]);
          insertedIndex = targetIndex;
        } else if (_semesters.length == targetIndex) {
          // Append at the end which matches the target
          _semesters.add([{'cu': 2, 'grade': 'A'}]);
          insertedIndex = _semesters.length - 1;
        } else {
          // Fill intermediate semesters with defaults, then append
          while (_semesters.length < targetIndex) {
            _semesters.add([{'cu': 2, 'grade': 'A'}]);
          }
          _semesters.add([{'cu': 2, 'grade': 'A'}]);
          insertedIndex = _semesters.length - 1;
        }
        _initialized = true;
      });
    }

    // After adding, offer to save the newly added semester to the vault
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn || auth.userId == null) {
      final goLogin = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Save to vault'),
          content: const Text('You are not logged in. Login to save semesters to the vault. Do you want to login now?'),
          actions: [
            TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('No')),
            TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Yes')),
          ],
        ),
      );
      if (goLogin == true) {
        if (!mounted) return;
        Navigator.pushNamed(context, '/login');
      }
      return;
    }

    final save = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Save to vault'),
        content: const Text('Do you want to save the newly added semester to your vault now?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Yes')),
        ],
      ),
    );

    if (save != true) return;

    // Ensure insertedIndex is valid
    if (insertedIndex < 0 || insertedIndex >= _semesters.length) return;
    final sem = _semesters[insertedIndex];
    int semTotalCu = 0;
    double semPoints = 0.0;
    final courseMaps = <Map<String, dynamic>>[];
    const gradePoints = {"A": 5.0, "B+": 4.5, "B": 4.0, "C+": 3.5, "C": 3.0, "D+": 2.5, "D": 2.0, "F": 0.0};
    for (var c in sem) {
      final cu = c['cu'] as int;
      final grade = (c['grade'] as String).toUpperCase();
      final gp = gradePoints[grade] ?? 0.0;
      semPoints += gp * cu;
      semTotalCu += cu;
      courseMaps.add({'name': 'Course', 'credit_units': cu, 'grade_letter': grade});
    }

    final semGpa = semTotalCu > 0 ? (semPoints / semTotalCu) : 0.0;

    // compute cumulative up to this semester
    int cumulativeCu = 0;
    double cumulativePoints = 0.0;
    for (int i = 0; i <= insertedIndex; i++) {
      for (var c in _semesters[i]) {
        final cu = c['cu'] as int;
        final grade = (c['grade'] as String).toUpperCase();
        final gp = gradePoints[grade] ?? 0.0;
        cumulativePoints += gp * cu;
        cumulativeCu += cu;
      }
    }
    final cumulativeCgpa = cumulativeCu > 0 ? (cumulativePoints / cumulativeCu) : 0.0;

    final insertedAcadYear = (insertedIndex ~/ 2) + 1;
    final insertedSemNum = (insertedIndex % 2) + 1;
    await _vault.saveSemester(auth.userId!, insertedAcadYear, insertedSemNum, semTotalCu, double.parse(semGpa.toStringAsFixed(4)), double.parse(cumulativeCgpa.toStringAsFixed(4)), courseMaps);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Semester saved to vault.')));
  }

  void _reset() {
    setState(() {
      _semesters.clear();
      _selectedYear = 1;
      _selectedSemester = 1;
      _initialized = false;
      _computed = false;
      _newCgpaFull5 = '';
      _newCgpaTrunc2 = '';
    });
  }

  void _addCourseToSemester(int semIdx) {
    setState(() {
      _semesters[semIdx].add({'cu': 2, 'grade': 'A'});
    });
  }

  void _initializeSemesters() {
    final count = (_selectedYear - 1) * 2 + _selectedSemester;
    if (count <= 0) return;
    setState(() {
      _semesters.clear();
      for (var i = 0; i < count; i++) {
        _semesters.add([
          {'cu': 2, 'grade': 'A'},
          {'cu': 2, 'grade': 'A'},
        ]);
      }
      _initialized = true;
    });
  }

  int get _computedSemesters => ((_academicYear - 1) * 2) + _academicSemester;

  void _prepareQuickSemesterControllers() {
    for (final c in _semesterGpaCtrls) {
      c.dispose();
    }
    for (final c in _semesterCuCtrls) {
      c.dispose();
    }
    _semesterGpaCtrls.clear();
    _semesterCuCtrls.clear();

    final count = _computedSemesters;
    for (int i = 0; i < count; i++) {
      _semesterGpaCtrls.add(TextEditingController());
      _semesterCuCtrls.add(TextEditingController());
    }
    _semesterEntryIndex = 0;
    setState(() {});
  }

  void _disposeQuickControllers() {
    for (final c in _semesterGpaCtrls) { c.dispose(); }
    for (final c in _semesterCuCtrls) { c.dispose(); }
    _semesterGpaCtrls.clear();
    _semesterCuCtrls.clear();
  }

  void _removeCourseFromSemester(int semIdx, int courseIdx) {
    setState(() {
      _semesters[semIdx].removeAt(courseIdx);
    });
  }

  void _computeCgpaFromCourses() {
    final allCourses = <Map<String, dynamic>>[];
    for (var sem in _semesters) {
      allCourses.addAll(sem);
    }
    if (allCourses.isEmpty) {
      setState(() {
        _newCgpaFull5 = '';
        _newCgpaTrunc2 = '';
        _computed = false;
      });
      return;
    }
    double totalPoints = 0.0;
    int totalCu = 0;
    const gradePoints = {"A": 5.0, "B+": 4.5, "B": 4.0, "C+": 3.5, "C": 3.0, "D+": 2.5, "D": 2.0, "F": 0.0};
    for (var c in allCourses) {
      final cu = c['cu'] as int;
      final grade = (c['grade'] as String).toUpperCase();
      final gp = gradePoints[grade] ?? 0.0;
      totalPoints += gp * cu;
      totalCu += cu;
    }
    final raw = totalCu > 0 ? totalPoints / totalCu : 0.0;
    final full5 = raw.toStringAsFixed(5);
    final intTrunc = (raw * 100).truncate();
    final truncVal = (intTrunc / 100.0).toStringAsFixed(2);
    setState(() {
      _newCgpaFull5 = full5;
      _newCgpaTrunc2 = truncVal;
      _computed = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _computeCgpaFromSemesters() {
    double totalPoints = 0.0;
    int totalCu = 0;
    for (int i = 0; i < _semesterGpaCtrls.length; i++) {
      final g = double.tryParse(_semesterGpaCtrls[i].text) ?? 0.0;
      final cu = int.tryParse(_semesterCuCtrls[i].text) ?? 0;
      totalPoints += g * cu;
      totalCu += cu;
    }
    if (totalCu == 0) {
      setState(() {
        _newCgpaFull5 = '';
        _newCgpaTrunc2 = '';
        _computed = false;
      });
      return;
    }
    final raw = totalPoints / totalCu;
    final full5 = raw.toStringAsFixed(5);
    final intTrunc = (raw * 100).truncate();
    final trunc2 = (intTrunc / 100.0).toStringAsFixed(2);
    setState(() {
      _newCgpaFull5 = full5;
      _newCgpaTrunc2 = trunc2;
      _computed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(child: Text('CGPA Tools')),
        actions: [
          if (!auth.isLoggedIn) ...[
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/login'),
              child: const Text('Register / Login', style: TextStyle(color: Colors.white)),
            ),
          ] else ...[
            TextButton(
              onPressed: () => auth.logout(),
              child: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
            ),
          ]
        ],
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Welcome card when no data
                  if (!_initialized && _newCgpaFull5.isEmpty)
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary, size: 28),
                                const SizedBox(width: 12),
                                Text('Welcome to CGPA\n Calculator', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text('Choose a calculation mode below to get started:', style: Theme.of(context).textTheme.bodyMedium),
                            Text('• Quick Mode: Enter semester GPA + credit units', style: Theme.of(context).textTheme.bodySmall),
                            Text('• Detailed Mode: Enter individual course grades', style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),

                  // Only show result cards when there's data
                  if (_newCgpaFull5.isNotEmpty)
                    Row(
                      children: [
                        Expanded(
                          child: Card(
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Full precision (5 d.p.)', style: Theme.of(context).textTheme.bodySmall),
                                  const SizedBox(height: 6),
                                  Text(_newCgpaFull5, style: Theme.of(context).textTheme.titleLarge),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Card(
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Displayed (2 d.p.)', style: Theme.of(context).textTheme.bodySmall),
                                  const SizedBox(height: 6),
                                  Text(_newCgpaTrunc2, style: Theme.of(context).textTheme.titleLarge),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.grey.shade50,
                    child: ExpansionTile(
                      title: Text('How CGPA is calculated', style: Theme.of(context).textTheme.titleMedium),
                      childrenPadding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('We support two calculation modes:', style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 6),
                            Text('• By semester GPA + CU – quick but less accurate (≈0.01 difference). Use this when you only have truncated GPAs.', style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 4),
                            Text('• By course credits + grades – most accurate. Enter each course CU and grade across semesters; we compute cumulative CGPA.', style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 8),
                            Text('Recommendation: use the per-course mode for highest accuracy. You can save semester data to the vault for reuse.', style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    elevation: 2,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text('Select Calculation Mode', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        ),
                        ListTile(
                          leading: Icon(_mode == 0 ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: _mode == 0 ? Theme.of(context).colorScheme.primary : null),
                          title: const Text('By semester GPA + CU'),
                          onTap: () => setState(() => _mode = 0),
                        ),
                        ListTile(
                          leading: Icon(_mode == 1 ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: _mode == 1 ? Theme.of(context).colorScheme.primary : null),
                          title: const Text('By course scores (detailed)'),
                          onTap: () => setState(() => _mode = 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_mode == 0) ...[
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.speed, size: 28),
                                const SizedBox(width: 12),
                                Text('Quick Mode', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text('Quick mode: enter semester GPA and CU for each past semester (sequential).', style: Theme.of(context).textTheme.bodyMedium),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButton<int>(
                                    value: _academicYear,
                                    items: List.generate(6, (i) => DropdownMenuItem(value: i + 1, child: Text('Year ${i + 1}'))),
                                    onChanged: (v) => setState(() {
                                      _academicYear = v ?? 1;
                                    }),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DropdownButton<int>(
                                    value: _academicSemester,
                                    items: const [
                                      DropdownMenuItem(value: 1, child: Text('Semester 1')),
                                      DropdownMenuItem(value: 2, child: Text('Semester 2'))
                                    ],
                                    onChanged: (v) => setState(() {
                                      _academicSemester = v ?? 1;
                                    }),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: _prepareQuickSemesterControllers,
                              style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                              child: const Text('Prepare semester fields'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_semesterGpaCtrls.isNotEmpty) ...[
                      Text('Entering semester ${_semesterEntryIndex + 1} of ${_semesterGpaCtrls.length}'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _semesterGpaCtrls[_semesterEntryIndex],
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Semester GPA (Year ${(_semesterEntryIndex ~/ 2) + 1} • Sem ${(_semesterEntryIndex % 2) + 1})'),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _semesterCuCtrls[_semesterEntryIndex],
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Semester Credit Units'),
                      ),
                      const SizedBox(height: 8),
                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton(
                                onPressed: _semesterEntryIndex > 0 ? () => setState(() => _semesterEntryIndex--) : null,
                                style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                                child: const Text('Back'),
                              ),
                              const SizedBox(width: 16),
                              ElevatedButton(
                                onPressed: _semesterEntryIndex + 1 < _semesterGpaCtrls.length ? () => setState(() => _semesterEntryIndex++) : null,
                                style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                                child: const Text('Next'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: ElevatedButton(
                              onPressed: _semesterEntryIndex + 1 < _semesterGpaCtrls.length ? null : _computeCgpaFromSemesters,
                              style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                              child: const Text('Compute CGPA'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: TextButton(
                              onPressed: _disposeQuickControllers,
                              style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                              child: const Text('Clear'),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Computed CGPA', style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 8),
                              Text('Full precision (5 d.p.): ${_newCgpaFull5.isNotEmpty ? _newCgpaFull5 : '-'}'),
                              const SizedBox(height: 4),
                              Text('Displayed/Truncated (2 d.p.): ${_newCgpaTrunc2.isNotEmpty ? _newCgpaTrunc2 : '-'}'),
                              const SizedBox(height: 8),
                              Text('Note: quick mode uses semester GPAs which may be truncated; expect ≈0.01 inaccuracy. For best accuracy use the detailed per-course mode.', style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButton<int>(
                            value: _selectedYear,
                            items: List.generate(6, (i) => i + 1).map((y) => DropdownMenuItem(value: y, child: Text('Year $y'))).toList(),
                            onChanged: (v) => setState(() => _selectedYear = v ?? 1),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButton<int>(
                            value: _selectedSemester,
                            items: [1, 2].map((s) => DropdownMenuItem(value: s, child: Text('Semester $s'))).toList(),
                            onChanged: (v) => setState(() => _selectedSemester = v ?? 1),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (!_initialized) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _initializeSemesters,
                                style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                                child: const Text('Initialize semesters (auto-fill)'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Tooltip(
                              message: 'Loads saved semesters from your vault so you don\'t have to enter them manually.',
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _onLoadFromVaultPressed,
                                  style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                                  child: const Text('Load from vault'),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => Navigator.pushNamed(context, '/history'),
                                style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                                child: const Text('View saved'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _reset,
                              style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                              child: const Text('Reset'),
                            ),
                          ],
                        ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _addSemesterDetail,
                              style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                              icon: const Icon(Icons.add),
                              label: const Text('Add semester'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: _reset,
                            style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    ..._semesters.asMap().entries.map((e) {
                      final sIdx = e.key;
                      final sem = e.value;
                      final semTotalCu = sem.fold<int>(0, (p, c) => p + (c['cu'] as int));
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Semester ${sIdx + 1}'),
                                  Text('Total CU: $semTotalCu', style: Theme.of(context).textTheme.bodySmall),
                                  IconButton(
                                    onPressed: () => setState(() => _semesters.removeAt(sIdx)),
                                    style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ...sem.asMap().entries.map((cE) {
                                final cIdx = cE.key;
                                final course = cE.value;
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(child: Text('Course ${cIdx + 1}')),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 60,
                                      child: DropdownButton<int>(
                                        isExpanded: true,
                                        value: course['cu'],
                                        items: [2, 3, 4, 5].map((v) => DropdownMenuItem(value: v, child: Text(v.toString()))).toList(),
                                        onChanged: (v) => setState(() => course['cu'] = v ?? course['cu']),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 90,
                                      child: DropdownButton<String>(
                                        isExpanded: true,
                                        value: course['grade'],
                                        items: ['A', 'B+', 'B', 'C+', 'C', 'D+', 'D', 'F'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                                        onChanged: (v) => setState(() => course['grade'] = v ?? course['grade']),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      onPressed: () => _removeCourseFromSemester(sIdx, cIdx),
                                      style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                );
                              }),
                              const SizedBox(height: 6),
                              Center(
                                child: ElevatedButton.icon(
                                  onPressed: () => _addCourseToSemester(sIdx),
                                  style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add course'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    if (_initialized && !_computed && _semesters.isNotEmpty) ...[
                      ElevatedButton(
                        onPressed: _computeCgpaFromCourses,
                        style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                        child: const Text('Compute CGPA from courses'),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_computed) ...[
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                        onPressed: () async {
                          final auth = Provider.of<AuthProvider>(context, listen: false);
                          final bool isLoggedIn = auth.isLoggedIn;
                          final int? userId = auth.userId;
                          final messenger = ScaffoldMessenger.of(context);
                          if (!isLoggedIn) {
                            messenger.showSnackBar(const SnackBar(content: Text('Please login to save semesters.')));
                            return;
                          }
                          int cumulativeCu = 0;
                          double cumulativePoints = 0.0;
                          // fetch existing semesters to avoid duplicates
                          if (userId == null) return;
                          final uid = userId;
                          final existing = await _vault.getSemestersForUser(uid);
                          final existingPairs = existing.map((s) => '${s['academic_year']}_${s['semester_num']}').toSet();
                          int savedCount = 0;
                          for (int s = 0; s < _semesters.length; s++) {
                            final sem = _semesters[s];
                            int semTotalCu = 0;
                            double semPoints = 0.0;
                            final courseMaps = <Map<String, dynamic>>[];
                            for (var c in sem) {
                              final cu = c['cu'] as int;
                              final grade = (c['grade'] as String).toUpperCase();
                              const gradePoints = {"A": 5.0, "B+": 4.5, "B": 4.0, "C+": 3.5, "C": 3.0, "D+": 2.5, "D": 2.0, "F": 0.0};
                              final gp = gradePoints[grade] ?? 0.0;
                              semPoints += gp * cu;
                              semTotalCu += cu;
                              courseMaps.add({'name': 'Course', 'credit_units': cu, 'grade_letter': grade});
                            }
                            final semGpa = semTotalCu > 0 ? (semPoints / semTotalCu) : 0.0;
                            cumulativeCu += semTotalCu;
                            cumulativePoints += semPoints;
                            final cumulativeCgpa = cumulativeCu > 0 ? (cumulativePoints / cumulativeCu) : 0.0;
                            final acadYear = (s ~/ 2) + 1;
                            final semNum = (s % 2) + 1;
                            final key = '${acadYear}_$semNum';
                            if (existingPairs.contains(key)) continue; // don't re-save existing
                            await _vault.saveSemester(uid, acadYear, semNum, semTotalCu, double.parse(semGpa.toStringAsFixed(4)), double.parse(cumulativeCgpa.toStringAsFixed(4)), courseMaps);
                            savedCount++;
                          }
                          if (!mounted) return;
                          messenger.showSnackBar(SnackBar(content: Text(savedCount > 0 ? 'Saved $savedCount new semester(s) to vault.' : 'No new semesters to save.')));
                        },
                        icon: const Icon(Icons.save),
                        label: const Text('Save all semesters'),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_computed || _newCgpaFull5.isNotEmpty)
                      Card(
                        elevation: 4,
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.bar_chart, size: 20),
                                  const SizedBox(width: 8),
                                  Text('Computed CGPA', style: Theme.of(context).textTheme.titleMedium),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Center(child: Text(_newCgpaFull5.isNotEmpty ? _newCgpaFull5 : '-', style: Theme.of(context).textTheme.displaySmall)),
                              const SizedBox(height: 6),
                              Center(child: Text('Displayed: ${_newCgpaTrunc2.isNotEmpty ? _newCgpaTrunc2 : '-'}', style: Theme.of(context).textTheme.headlineSmall)),
                              const SizedBox(height: 8),
                              Text('Note: full precision is shown above (5 d.p.). Display/truncated value (2 d.p.) is what you would commonly report. Quick mode may differ by ≈0.01.', style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _bottomIcon(Icons.arrow_back, 'Back', () => Navigator.maybePop(context)),
            _bottomIcon(Icons.home, 'Home', () => Navigator.pushReplacementNamed(context, '/')),
            _bottomIcon(Icons.exit_to_app, 'Exit', () => SystemNavigator.pop()),
          ],
        ),
      ),
    );
  }

  Widget _bottomIcon(IconData icon, String label, VoidCallback onTap) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onTap,
          style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
          icon: Icon(icon, size: 28),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}