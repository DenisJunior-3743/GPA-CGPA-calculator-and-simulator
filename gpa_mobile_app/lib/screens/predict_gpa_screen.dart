import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../calculators/cgpa_calculator.dart';
import '../providers/auth_provider.dart';

class PredictGpaScreen extends StatefulWidget {
  const PredictGpaScreen({super.key});

  @override
  State<PredictGpaScreen> createState() => _PredictGpaScreenState();
}

class _PredictGpaScreenState extends State<PredictGpaScreen> {
  final _currentCgpaCtrl = TextEditingController();
  final _totalCuCtrl = TextEditingController();
  final _upcomingCuCtrl = TextEditingController();
  final _targetCgpaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Re-evaluate validation as soon as inputs change
    _currentCgpaCtrl.addListener(() => setState(() {}));
    _totalCuCtrl.addListener(() => setState(() {}));
    _upcomingCuCtrl.addListener(() => setState(() {}));
    _targetCgpaCtrl.addListener(() => setState(() {}));
    _upcomingCourseCountCtrl.addListener(() => setState(() {}));
  }

  int _step = 0; // current step index

  // previous CU mode
  int _mode = 0; // 0 = total, 1 = by-semester

  // semester metadata
  int _academicYear = 1;
  int _academicSemester = 1; // 1 or 2
  bool _semesterProvideTotals = true; // totals vs per-course

  // per-semester controllers
  final List<TextEditingController> _semesterTotals = [];
  final List<TextEditingController> _semesterCourseCountCtrls = [];
  final List<List<int>> _semesterCourseCus = [];
  int _semesterEntryIndex = 0; // current semester being entered (sequential)

  // upcoming semester per-course support
  final _upcomingCourseCountCtrl = TextEditingController(text: '2');
  final List<int> _upcomingCourseCus = [];
  bool _upcomingProvidePerCourse = false;

  String _message = '';
  final String _predictedCgpaFull5 = '';
  final String _predictedCgpaTrunc2 = '';

  @override
  void dispose() {
    _currentCgpaCtrl.dispose();
    _totalCuCtrl.dispose();
    _upcomingCuCtrl.dispose();
    _upcomingCourseCountCtrl.dispose();
    _targetCgpaCtrl.dispose();
    for (final c in _semesterTotals) {
      c.dispose();
    }
    for (final c in _semesterCourseCountCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  int get _computedSemesters => ((_academicYear - 1) * 2) + _academicSemester;

  void _prepareSemesters() {
    for (final c in _semesterTotals) {
      c.dispose();
    }
    _semesterTotals.clear();
    for (final c in _semesterCourseCountCtrls) {
      c.dispose();
    }
    _semesterCourseCountCtrls.clear();
    _semesterCourseCus.clear();

    final count = _computedSemesters;
    for (int i = 0; i < count; i++) {
      final totCtrl = TextEditingController();
      final cntCtrl = TextEditingController(text: '2');
      _semesterTotals.add(totCtrl);
      _semesterCourseCountCtrls.add(cntCtrl);
      _semesterCourseCus.add(List<int>.filled(2, 2));
    }
    // Add listeners so typing immediately enables Next when valid
    for (final ctrl in _semesterTotals) {
      ctrl.addListener(() => setState(() {}));
    }
    for (final ctrl in _semesterCourseCountCtrls) {
      ctrl.addListener(() => setState(() {}));
    }
    _semesterEntryIndex = 0;
    setState(() {});
  }

  void _prepareCourseFieldsForSemester(int idx) {
    final n = int.tryParse(_semesterCourseCountCtrls[idx].text) ?? 0;
    if (n <= 0) {
      return;
    }
    _semesterCourseCus[idx] = List<int>.filled(n, 2);
    _computeSemesterTotal(idx);
    setState(() {});
  }

  void _computeSemesterTotal(int idx) {
    if (idx < 0 || idx >= _semesterCourseCus.length) return;
    final sum = _semesterCourseCus[idx].fold<int>(0, (a, b) => a + b);
    // ensure a controller exists
    if (idx < _semesterTotals.length) {
      _semesterTotals[idx].text = sum.toString();
    }
  }

  void _prepareUpcomingCourseFields() {
    final n = int.tryParse(_upcomingCourseCountCtrl.text) ?? 0;
    if (n <= 0) return;
    _upcomingCourseCus.clear();
    _upcomingCourseCus.addAll(List<int>.filled(n, 2));
    _computeUpcomingTotal();
    setState(() {});
  }

  void _computeUpcomingTotal() {
    final sum = _upcomingCourseCus.fold<int>(0, (a, b) => a + b);
    _upcomingCuCtrl.text = sum.toString();
  }

  // Auto-generate semester controllers when academic year/semester are selected
  void _generateSemestersIfNeeded() {
    final count = _computedSemesters;
    if (_semesterTotals.length != count) {
      _prepareSemesters();
    }
  }

  bool _validateStep() {
    switch (_step) {
      case 0:
        final v = double.tryParse(_currentCgpaCtrl.text);
        return v != null && v >= 0 && v <= 5.0;
      case 1:
        if (_mode == 0) {
          final v = int.tryParse(_totalCuCtrl.text);
          return v != null && v >= 0;
        } else {
          // sequential entry: validate only the current semester being entered
          if (_semesterTotals.isEmpty && _semesterCourseCountCtrls.isEmpty) {
            return false;
          }
          if (_semesterProvideTotals) {
            final ctrl = _semesterTotals[_semesterEntryIndex];
            final v = int.tryParse(ctrl.text);
            return v != null && v >= 0;
          } else {
            final cntCtrl = _semesterCourseCountCtrls[_semesterEntryIndex];
            final n = int.tryParse(cntCtrl.text) ?? 0;
            if (n <= 0) return false;
            final row = _semesterCourseCus[_semesterEntryIndex];
            if (row.isEmpty) return false;
            for (final cu in row) {
              if (cu < 1) return false;
            }
            return true;
          }
        }
      case 2:
        final v = int.tryParse(_upcomingCuCtrl.text);
        return v != null && v > 0;
      case 3:
        final v = double.tryParse(_targetCgpaCtrl.text);
        return v != null && v >= 0 && v <= 5.0;
      default:
        return true;
    }
  }

  void _next() {
    setState(() {
      _message = '';
    });
    if (!_validateStep()) {
      setState(() => _message = 'Complete current step to continue.');
      return;
    }
    // If we're in semester-by-semester mode, advance within the semester entries first
    if (_step == 1 && _mode == 1) {
      final total = _computedSemesters;
      if (_semesterEntryIndex < total - 1) {
        setState(() => _semesterEntryIndex++);
        return;
      }
    }
    if (_step < 4) {
      setState(() => _step++);
    }
  }

  void _prev() {
    setState(() {
      _message = '';
    });
    if (_step > 0) {
      setState(() => _step--);
    }
  }

  void _compute() {
    setState(() => _message = '');
    final oldCgpa = double.tryParse(_currentCgpaCtrl.text) ?? -1.0;
    if (oldCgpa < 0) {
      setState(() => _message = 'Invalid current CGPA');
      return;
    }

    int oldTotal = 0;
    if (_mode == 0) {
      oldTotal = int.tryParse(_totalCuCtrl.text) ?? 0;
    } else {
      if (_semesterProvideTotals) {
        oldTotal = _semesterTotals.map((c) => int.tryParse(c.text) ?? 0).fold(0, (a, b) => a + b);
      } else {
        oldTotal = _semesterCourseCus.fold(0, (sum, row) => sum + row.fold(0, (a, b) => a + b));
      }
    }

    final newCu = int.tryParse(_upcomingCuCtrl.text) ?? 0;
    final target = double.tryParse(_targetCgpaCtrl.text) ?? -1.0;
    if (target < 0) {
      setState(() => _message = 'Invalid target');
      return;
    }

    try {
      final req = requiredGpaForTarget(oldCgpa, oldTotal, newCu, target, decimalPlaces: 4);
      if (req.isNaN) {
        setState(() => _message = 'Cannot compute with given inputs');
      } else if (req > 5.0) {
        setState(() => _message = 'Required GPA = ${req.toStringAsFixed(4)} (Not achievable)');
      } else {
        setState(() => _message = 'You need a semester GPA of ${req.toStringAsFixed(4)} to reach your target.');
      }
    } catch (e) {
      setState(() => _message = 'Error: $e');
    }
  }

  Widget _header() => Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Step ${_step + 1}/5', style: const TextStyle(fontWeight: FontWeight.w600)), Text(_title())]),
        ),
      );

  String _title() {
    switch (_step) {
      case 0:
        return 'Enter current CGPA';
      case 1:
        return 'Provide total CU for the current CGPA';
      case 2:
        return 'Total CU for the semester to be predicted';
      case 3:
        return 'Target CGPA';
      case 4:
        return 'Review & Compute';
      default:
        return '';
    }
  }

  // Build only current step's content — other steps are not built at all
  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Start by entering your current CGPA.'),
          const SizedBox(height: 8),
          TextField(controller: _currentCgpaCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Current CGPA', hintText: 'e.g. 3.45')),
        ]);

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Choose how to provide your total credit units for the CGPA you have entered.'),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Total CU')),
                ButtonSegment(value: 1, label: Text('By semester')),
              ],
              selected: <int>{_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 10),
            if (_mode == 0) ...[
              const Text('Provide the total credit units you have completed.'),
              const SizedBox(height: 8),
              TextField(controller: _totalCuCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total CU completed')),
            ],
            if (_mode == 1) ...[
              const SizedBox(height: 8),
              const Text('Select current academic year & semester to compute number of semesters.'),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _academicYear,
                    decoration: const InputDecoration(labelText: 'Year'),
                    items: List.generate(6, (i) => DropdownMenuItem(value: i + 1, child: Text('Year ${i + 1}'))),
                    onChanged: (v) => setState(() {
                      _academicYear = v ?? 1;
                      _generateSemestersIfNeeded();
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _academicSemester,
                    decoration: const InputDecoration(labelText: 'Semester'),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Semester 1')),
                      DropdownMenuItem(value: 2, child: Text('Semester 2')),
                    ],
                    onChanged: (v) => setState(() {
                      _academicSemester = v ?? 1;
                      _generateSemestersIfNeeded();
                    }),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Totals per semester')),
                  ButtonSegment(value: false, label: Text('Per-course breakdown')),
                ],
                selected: <bool>{_semesterProvideTotals},
                onSelectionChanged: (s) => setState(() => _semesterProvideTotals = s.first),
              ),
              const SizedBox(height: 8),
              // Sequential semester input: only show the current semester's fields
              if (_semesterTotals.isNotEmpty && _semesterProvideTotals) ...[
                Text('Entering semester ${_semesterEntryIndex + 1} of ${_semesterTotals.length}'),
                const SizedBox(height: 8),
                Padding(padding: const EdgeInsets.symmetric(vertical: 6.0), child: TextField(controller: _semesterTotals[_semesterEntryIndex], keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Year ${(_semesterEntryIndex ~/ 2) + 1} • Sem ${(_semesterEntryIndex % 2) + 1} CU', helperText: 'Enter total CU for this semester'))),
              ],
              if (_semesterCourseCountCtrls.isNotEmpty && !_semesterProvideTotals) ...[
                Text('Entering semester ${_semesterEntryIndex + 1} of ${_semesterCourseCountCtrls.length}'),
                const SizedBox(height: 8),
                          Row(children: [Expanded(child: TextField(controller: _semesterCourseCountCtrls[_semesterEntryIndex], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Number of courses'))), const SizedBox(width: 8), ElevatedButton(onPressed: () => _prepareCourseFieldsForSemester(_semesterEntryIndex), child: const Text('Make fields'))]),
                const SizedBox(height: 8),
                          if (_semesterCourseCus.length > _semesterEntryIndex)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: List.generate(_semesterCourseCus[_semesterEntryIndex].length, (ci) => SizedBox(
                                width: 120,
                                child: DropdownButtonFormField<int>(
                                  initialValue: _semesterCourseCus[_semesterEntryIndex][ci],
                                  decoration: InputDecoration(labelText: 'Course ${ci + 1} CU'),
                                  items: [2, 3, 4, 5].map((v) => DropdownMenuItem(value: v, child: Text(v.toString()))).toList(),
                                  onChanged: (v) {
                                    final val = v ?? 2;
                                    _semesterCourseCus[_semesterEntryIndex][ci] = val;
                                    _computeSemesterTotal(_semesterEntryIndex);
                                    setState(() {});
                                  },
                                ),
                              )),
                            ),
              ],
            ],
          ],
        );

      case 2:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 8),
          const Text('Enter total CU for the semester to be predicted.'),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Per-course breakdown')),
              ButtonSegment(value: false, label: Text('Enter total CU')),
            ],
            selected: <bool>{_upcomingProvidePerCourse},
            onSelectionChanged: (s) => setState(() => _upcomingProvidePerCourse = s.first),
          ),
          const SizedBox(height: 8),
          if (!_upcomingProvidePerCourse) ...[
            TextField(controller: _upcomingCuCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Upcoming semester CU')),
          ] else ...[
            Row(children: [Expanded(child: TextField(controller: _upcomingCourseCountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Number of courses'))), const SizedBox(width: 8), ElevatedButton(onPressed: _prepareUpcomingCourseFields, child: const Text('Make fields'))]),
            const SizedBox(height: 8),
            if (_upcomingCourseCus.isNotEmpty)
              Wrap(spacing: 8, runSpacing: 8, children: List.generate(_upcomingCourseCus.length, (ci) => SizedBox(width: 120, child: DropdownButtonFormField<int>(initialValue: _upcomingCourseCus[ci], decoration: InputDecoration(labelText: 'Course ${ci + 1} CU'), items: [2, 3, 4, 5].map((v) => DropdownMenuItem(value: v, child: Text(v.toString()))).toList(), onChanged: (v) { final val = v ?? 2; _upcomingCourseCus[ci] = val; _computeUpcomingTotal(); setState(() {});})))),
          ],
        ]);

      case 3:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 8),
          const Text('Enter your target CGPA.'),
          const SizedBox(height: 8),
          TextField(controller: _targetCgpaCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Target CGPA', hintText: 'e.g. 4.00')),
        ]);

      case 4:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Card(
            color: Colors.grey.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Predict CGPA', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text('This tool can help you predict your GPA for the semester you have not completed. Provide your current CGPA and its associated total CU (directly or via semesters), then enter the upcoming semester GPA and CU. For best accuracy, enter GPA with more decimal places; otherwise expect ~0.01 inaccuracy.', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Review', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text('Current CGPA: ${_currentCgpaCtrl.text}'),
                  const SizedBox(height: 6),
                  Text('Previous CU: ${_mode == 0 ? _totalCuCtrl.text : (_semesterProvideTotals ? _semesterTotals.map((c) => c.text).join(' | ') : _semesterCourseCus.map((r) => r.join(',')).join(' || '))}'),
                  const SizedBox(height: 6),
                  Text('Upcoming CU: ${_upcomingCuCtrl.text}'),
                  const SizedBox(height: 6),
                  Text('Target CGPA: ${_targetCgpaCtrl.text}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              width: 360,
              child: ElevatedButton(
                onPressed: _compute,
                style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                child: const Text('Compute required GPA'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_message.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(12.0), child: Text(_message))),
          if (_predictedCgpaFull5.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(12.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Predicted CGPA (5 d.p.): $_predictedCgpaFull5'), const SizedBox(height: 6), Text('Predicted CGPA (truncated 2 d.p.): $_predictedCgpaTrunc2'), const SizedBox(height: 6), Text('Note: More decimal places in semester GPA improves accuracy (≈0.01).', style: Theme.of(context).textTheme.bodySmall)]))),
        ]);

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    // ensure semesters exist if user toggled by-semester and picked a year/semester
    if (_mode == 1) {
      _generateSemestersIfNeeded();
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Predict GPA'),
        actions: [
          if (!auth.isLoggedIn) TextButton(onPressed: () => Navigator.pushNamed(context, '/login'), child: const Text('Register/Login', style: TextStyle(color: Colors.white)))
          else TextButton(onPressed: () => auth.logout(), child: const Text('Logout', style: TextStyle(color: Colors.redAccent)))
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: LayoutBuilder(builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _header(),
                const SizedBox(height: 12),
                SingleChildScrollView(child: _buildStepContent()),
                const SizedBox(height: 12),
                if (_message.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 6.0), child: Text(_message, style: TextStyle(color: Theme.of(context).colorScheme.error))),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  TextButton.icon(onPressed: _prev, icon: const Icon(Icons.arrow_back), label: const Text('Back')),
                  Row(children: [TextButton(onPressed: () => setState(() => _step = 4), child: const Text('Skip to Review')), const SizedBox(width: 8), Builder(builder: (ctx) {
                    final isValid = _validateStep();
                    return ElevatedButton(
                      onPressed: isValid ? _next : null,
                      style: ButtonStyle(
                        padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                        overlayColor: WidgetStateProperty.all(Colors.transparent),
                      ),
                      child: const Text('Next'),
                    );
                  })]),
                  // placeholder to keep spacing consistent
                  const SizedBox(width: 8),
                ])
              ,
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(children: [IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back, size: 28)), const SizedBox(height: 4), const Text('Back', style: TextStyle(fontSize: 12))]),
                    Column(children: [IconButton(onPressed: () => Navigator.pushReplacementNamed(context, '/'), icon: const Icon(Icons.home, size: 28)), const SizedBox(height: 4), const Text('Home', style: TextStyle(fontSize: 12))]),
                    Column(children: [IconButton(onPressed: () => SystemNavigator.pop(), icon: const Icon(Icons.exit_to_app, size: 28)), const SizedBox(height: 4), const Text('Exit', style: TextStyle(fontSize: 12))]),
                  ],
                ),
              ]),
            ),
          );
        }),
      ),
    );
  }
}
