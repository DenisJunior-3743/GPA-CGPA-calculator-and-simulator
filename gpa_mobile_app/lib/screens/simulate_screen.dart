import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gpa_mobile_app/calculators/simulator.dart';

class SimulateScreen extends StatefulWidget {
  const SimulateScreen({super.key});

  @override
  State<SimulateScreen> createState() => _SimulateScreenState();
}

class _SimulateScreenState extends State<SimulateScreen> {
  final _numCoursesCtrl = TextEditingController();
  final List<int> _cuValues = [];
  final _targetGpaCtrl = TextEditingController();

  int _step = 0; // 0 = num courses, 1 = enter CUs & options, 2 = results
  String _error = '';

  bool _excludeF = true;
  List<SimulationResult> _results = [];
  bool _loading = false;

  int _resultPage = 0;
  static const int _perPage = 5;

  void _prepareCourseFields() {
    final n = int.tryParse(_numCoursesCtrl.text) ?? 0;
    if (n <= 0) {
      setState(() => _error = 'Enter a valid number of courses');
      return;
    }
    _cuValues.clear();
    for (int i = 0; i < n; i++) {
      _cuValues.add(2); // default CU
    }
    setState(() {
      _error = '';
      _step = 1;
    });
  }

  void _simulate() {
    final n = _cuValues.length;
    if (n == 0) {
      setState(() => _error = 'Prepare course CU fields first');
      return;
    }
    final cus = List<int>.from(_cuValues);
    if (cus.isEmpty || cus.any((x) => x <= 0)) {
      setState(() => _error = 'All courses must have a positive CU');
      return;
    }
    final target = double.tryParse(_targetGpaCtrl.text);
    if (target == null || target < 0 || target > 5.0) {
      setState(() => _error = 'Enter valid target GPA (0.0 - 5.0)');
      return;
    }

    setState(() {
      _error = '';
      _loading = true;
      _results = [];
      _resultPage = 0;
    });

    Future(() {
      final combos = simulateGradeCombinations(n, target, cus, maxResults: 50, excludeF: _excludeF);
      if (mounted) {
        setState(() {
          _results = combos;
          _loading = false;
          _step = 2;
        });
      }
    });
  }

  @override
  void dispose() {
    _numCoursesCtrl.dispose();
    _targetGpaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Simulate Grade Combinations')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: LayoutBuilder(builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Card(
            color: Colors.grey.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Simulation tips', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text('We will generate realistic grade combinations (worst-case first) that achieve your target semester GPA. Enter the number of courses, then the credit units per course, then run simulate. Results are paginated (5 per page).', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          if (_step == 0) ...[
            TextField(controller: _numCoursesCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Number of courses', hintText: 'e.g. 5')),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _prepareCourseFields, child: const Text('Next: Enter course CUs')),
          ],
          if (_step == 1) ...[
            Text('Enter credit units per course', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Column(children: [
              ..._cuValues.asMap().entries.map((e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Row(children: [
                      Expanded(child: Text('Course ${e.key + 1}', style: Theme.of(context).textTheme.bodyMedium)),
                      const SizedBox(width: 12),
                      DropdownButton<int>(
                        value: _cuValues[e.key],
                        items: [2, 3, 4, 5].map((v) => DropdownMenuItem(value: v, child: Text('$v'))).toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _cuValues[e.key] = val);
                        },
                      ),
                    ]),
                  )),
              const SizedBox(height: 8),
              TextField(controller: _targetGpaCtrl, keyboardType: TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Target semester GPA', hintText: 'e.g. 3.5')),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                const Text('Exclude F:'),
                Switch(value: _excludeF, onChanged: (v) => setState(() => _excludeF = v)),
              ]),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _simulate, child: const Text('Simulate')),
            ]),
          ],
          if (_step == 2) ...[
            const SizedBox(height: 6),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (!_loading && _results.isEmpty) const Text('No combinations found.'),
            if (!_loading && _results.isNotEmpty) Column(children: [
              Text('Found ${_results.length} combinations', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: min(_perPage, _results.length - _resultPage * _perPage),
                itemBuilder: (ctx, i) {
                  final idx = _resultPage * _perPage + i;
                  final r = _results[idx];
                  return Card(margin: const EdgeInsets.symmetric(vertical: 6.0), child: ListTile(
                    title: Text('Achieved GPA: ${r.achievedGpa.toStringAsFixed(2)}'),
                    subtitle: Text(r.combo.join(' | ')),
                  ));
                },
              ),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                IconButton(icon: const Icon(Icons.arrow_back), onPressed: _resultPage > 0 ? () => setState(() => _resultPage--) : null),
                Text('Page ${_resultPage + 1} / ${((_results.length - 1) ~/ _perPage) + 1}'),
                IconButton(icon: const Icon(Icons.arrow_forward), onPressed: (_resultPage + 1) * _perPage < _results.length ? () => setState(() => _resultPage++) : null),
              ])
            ]),
          ],
          if (_error.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text(_error, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _bottomIcon(Icons.arrow_back, 'Back', () {
              if (_step > 0) {
                setState(() => _step--);
              } else {
                Navigator.maybePop(context);
              }
            }),
            _bottomIcon(Icons.home, 'Home', () => Navigator.pushReplacementNamed(context, '/')),
            _bottomIcon(Icons.exit_to_app, 'Exit', () => SystemNavigator.pop()),
          ]),
                ]),
            ),
          );
        }),
      ),
    );
  }
}

Widget _bottomIcon(IconData icon, String label, VoidCallback onTap) {
  return Column(
    children: [
      IconButton(onPressed: onTap, icon: Icon(icon, size: 28)),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );

  
}

