import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../calculators/cgpa_calculator.dart';
import '../providers/auth_provider.dart';

class CgpaPredictionScreen extends StatefulWidget {
  const CgpaPredictionScreen({super.key});

  @override
  State<CgpaPredictionScreen> createState() => _CgpaPredictionScreenState();
}

class _CgpaPredictionScreenState extends State<CgpaPredictionScreen> {
  final _currentCgpaCtrl = TextEditingController();
  final _currentCuCtrl = TextEditingController();
  final _upcomingGpaCtrl = TextEditingController();
  final _upcomingCuCtrl = TextEditingController();

  // upcoming per-course option
  bool _upcomingPerCourse = false;
  final _upcomingCourseCount = TextEditingController(text: '2');
  final List<int> _upcomingCourseCus = [];

  int _step = 0;
  String _message = '';
  String _predictedFull5 = '';
  String _predictedTrunc2 = '';

  @override
  void dispose() {
    _currentCgpaCtrl.dispose();
    _currentCuCtrl.dispose();
    _upcomingGpaCtrl.dispose();
    _upcomingCuCtrl.dispose();
    _upcomingCourseCount.dispose();
    super.dispose();
  }

  bool _validate() {
    switch (_step) {
      case 0:
        final v = double.tryParse(_currentCgpaCtrl.text);
        final cu = int.tryParse(_currentCuCtrl.text);
        return v != null && v >= 0 && v <= 5.0 && cu != null && cu >= 0;
      case 1:
        if (!_upcomingPerCourse) {
          final cu = int.tryParse(_upcomingCuCtrl.text);
          return cu != null && cu > 0;
        } else {
          final n = int.tryParse(_upcomingCourseCount.text) ?? 0;
          if (n <= 0) return false;
          return _upcomingCourseCus.length == n;
        }
      case 2:
        final g = double.tryParse(_upcomingGpaCtrl.text);
        return g != null && g >= 0 && g <= 5.0;
      default:
        return true;
    }
  }

  void _prepareUpcomingCourseFields() {
    final n = int.tryParse(_upcomingCourseCount.text) ?? 0;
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

  void _next() {
    setState(() => _message = '');
    if (!_validate()) {
      setState(() => _message = 'Complete current step correctly to continue.');
      return;
    }
    if (_step < 2) setState(() => _step++);
  }

  void _prev() {
    if (_step > 0) setState(() => _step--);
  }

  void _predict() {
    setState(() => _message = '');
    final oldCgpa = double.tryParse(_currentCgpaCtrl.text) ?? -1.0;
    final oldCu = int.tryParse(_currentCuCtrl.text) ?? 0;
    final upcomingGpa = double.tryParse(_upcomingGpaCtrl.text) ?? -1.0;
    final upcomingCu = int.tryParse(_upcomingCuCtrl.text) ?? 0;
    if (oldCgpa < 0 || upcomingGpa < 0 || upcomingCu <= 0) {
      setState(() => _message = 'Invalid inputs for prediction');
      return;
    }
    try {
      final predicted = updateCgpa(oldCgpa, oldCu, upcomingGpa, upcomingCu, decimalPlaces: 5);
      final trunc = truncateDouble(predicted, 2).toStringAsFixed(2);
      setState(() {
        _predictedFull5 = predicted.toStringAsFixed(5);
        _predictedTrunc2 = trunc;
      });
    } catch (e) {
      setState(() => _message = 'Error: $e');
    }
  }

  Widget _stepContent() {
    switch (_step) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Enter your current CGPA and total credit units.'),
          const SizedBox(height: 8),
          TextField(controller: _currentCgpaCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Current CGPA', hintText: 'e.g. 3.456')),
          const SizedBox(height: 8),
          TextField(controller: _currentCuCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total completed CU')),
        ]);
      case 1:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Provide upcoming semester credit units (total or per-course).'),
          const SizedBox(height: 8),
          SwitchListTile(value: _upcomingPerCourse, onChanged: (v) => setState(() => _upcomingPerCourse = v), title: const Text('Provide per-course CU')),
          const SizedBox(height: 8),
          if (!_upcomingPerCourse) ...[
            TextField(controller: _upcomingCuCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Upcoming semester total CU')),
          ] else ...[
            Row(
              children: [
                Expanded(child: TextField(controller: _upcomingCourseCount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Number of courses'))),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _prepareUpcomingCourseFields,
                  style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                  child: const Text('Make fields'),
                )
              ],
            ),
            const SizedBox(height: 8),
            if (_upcomingCourseCus.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(
                  _upcomingCourseCus.length,
                  (i) => SizedBox(
                    width: 120,
                    child: DropdownButtonFormField<int>(
                      initialValue: _upcomingCourseCus[i],
                      decoration: InputDecoration(labelText: 'Course ${i + 1} CU'),
                      items: [2, 3, 4, 5].map((v) => DropdownMenuItem(value: v, child: Text(v.toString()))).toList(),
                      onChanged: (v) {
                        _upcomingCourseCus[i] = v ?? 2;
                        _computeUpcomingTotal();
                        setState(() {});
                      },
                    ),
                  ),
                ),
              ),
        ]]);
      case 2:
      default:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Enter your  probable GPA and compute CGPA for the semester to be predic.'),
          const SizedBox(height: 8),
          TextField(controller: _upcomingGpaCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Upcoming semester GPA', hintText: 'e.g. 3.75')),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _predict, style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)), child: const Text('Predict CGPA')),
          const SizedBox(height: 12),
          if (_predictedFull5.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Predicted CGPA (5 d.p.): $_predictedFull5'),
                  const SizedBox(height: 6),
                  Text('Displayed (2 d.p.): $_predictedTrunc2'),
                  const SizedBox(height: 8),
                  Text('Tip: Enter GPA with more decimal places for accuracy; otherwise expect ~0.01 difference.', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            ),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Predict CGPA'),
        actions: [
          if (!auth.isLoggedIn)
              TextButton(
              onPressed: () => Navigator.pushNamed(context, '/login'),
              style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
              child: const Text('Register/Login', style: TextStyle(color: Colors.white)),
            )
          else
            TextButton(
              onPressed: () => auth.logout(),
              style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
              child: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
            )
        ],
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: Colors.grey.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Predict CGPA', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text('Provide current CGPA and its total credit units, then specify upcoming semester GPA and CU (total or per-course). For best accuracy, use GPA with more decimal places; otherwise expect ~0.01 inaccuracy.', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: SingleChildScrollView(child: _stepContent())),
              if (_message.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: Text(_message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_step > 0)
                    TextButton.icon(
                      onPressed: _prev,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back'),
                      style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                    )
                  else
                    const SizedBox.shrink(),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => setState(() => _step = 2),
                        style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
                        child: const Text('Skip to Compute'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _next,
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.all(Theme.of(context).colorScheme.primary),
                          foregroundColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                          overlayColor: WidgetStateProperty.all(Colors.transparent),
                          elevation: WidgetStateProperty.all(0),
                        ),
                        child: const Text('Next'),
                      )
                    ],
                  ),
                ],
              ),
            ],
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
          icon: Icon(icon, size: 28),
          style: ButtonStyle(overlayColor: WidgetStateProperty.all(Colors.transparent)),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
