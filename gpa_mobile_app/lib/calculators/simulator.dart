import 'dart:math';

double _truncate(double v, int decimals) {
  final factor = pow(10, decimals);
  return (v * factor).truncateToDouble() / factor;
}

const Map<String, double> gradePoints = {
  'A': 5.0,
  'B+': 4.5,
  'B': 4.0,
  'C+': 3.5,
  'C': 3.0,
  'D+': 2.5,
  'D': 2.0,
  'F': 0.0,
};

class SimulationResult {
  final List<String> combo;
  final double achievedGpa;

  SimulationResult(this.combo, this.achievedGpa);
}

/// Simulate grade combinations that meet [targetGpa] for the semester.
///
/// - [numCourses]: number of courses (must match [cus].length)
/// - [cus]: credit units per course
/// - [targetGpa]: desired semester GPA
/// Returns up to [maxResults] combinations ordered with worst-case first.
List<SimulationResult> simulateGradeCombinations(
  int numCourses,
  double targetGpa,
  List<int> cus, {
  int maxResults = 50,
  bool excludeF = true,
}) {
  if (numCourses <= 0) return [];
  if (cus.length != numCourses) throw ArgumentError('cus length must equal numCourses');

  // default letters ordered worst->best (to prefer worst-case first)
  final baseLetters = ['D', 'D+', 'C', 'C+', 'B', 'B+', 'A'];
  List<String> letters = List.from(baseLetters);
  if (!excludeF) letters.insert(0, 'F');

  final totalCu = cus.fold<int>(0, (p, e) => p + e);

  double calcGpa(List<String> combo) {
    double totalPoints = 0.0;
    for (int i = 0; i < combo.length; i++) {
      totalPoints += (gradePoints[combo[i]] ?? 0.0) * cus[i];
    }
    return _truncate(totalPoints / totalCu, 2);
  }

  double gradeVariance(List<String> combo) {
    final gps = combo.map((g) => gradePoints[g] ?? 0.0).toList();
    final mean = List.generate(gps.length, (i) => gps[i] * cus[i]).fold(0.0, (a, b) => a + b) / totalCu;
    double variance = 0.0;
    for (int i = 0; i < gps.length; i++) {
      variance += cus[i] * pow(gps[i] - mean, 2);
    }
    return variance / totalCu;
  }

  final List<SimulationResult> candidates = [];

  // Try constraint levels: Level 0 (no A), Level 1 (allow A)
  final constraintLevels = [
    letters.where((l) => l != 'A').toList(),
    letters,
  ];

  bool stop = false;

  for (final allowed in constraintLevels) {
    // Avoid exploding combinations: if total combos > 200000 skip brute force
    final totalCombos = pow(allowed.length, numCourses);
    if (totalCombos > 200000) {
      // fallback heuristic: try progressive upgrade search
      final built = _buildTargetCombinations(numCourses, cus, targetGpa, allowed, maxResults);
      candidates.addAll(built.map((b) => SimulationResult(b.item1, b.item2)));
      if (candidates.isNotEmpty) stop = true;
      if (stop) break;
      continue;
    }

    // iterate all combinations (worst->best because allowed is ordered worst->best)
    final indices = List<int>.filled(numCourses, 0);
    while (true) {
      final combo = List<String>.generate(numCourses, (i) => allowed[indices[i]]);
      final gpa = calcGpa(combo);
      // use a tolerance band: +-0.05
      if ((targetGpa - 0.05) <= gpa && gpa <= (targetGpa + 0.05)) {
        candidates.add(SimulationResult(combo, gpa));
      }

      // increment indices
      int pos = numCourses - 1;
      while (pos >= 0) {
        indices[pos]++;
        if (indices[pos] < allowed.length) break;
        indices[pos] = 0;
        pos--;
      }
      if (pos < 0) break;
    }

    if (candidates.isNotEmpty) break;
  }

  // If still empty, use heuristic builder
  if (candidates.isEmpty) {
    final built = _buildTargetCombinations(numCourses, cus, targetGpa, letters, maxResults);
    candidates.addAll(built.map((b) => SimulationResult(b.item1, b.item2)));
  }

  // Sort: closeness to target, then higher variance (more diverse), then fewer high grades
  candidates.sort((a, b) {
    final diffA = (targetGpa - a.achievedGpa).abs();
    final diffB = (targetGpa - b.achievedGpa).abs();
    if (diffA != diffB) return diffA.compareTo(diffB);
    final varA = gradeVariance(a.combo);
    final varB = gradeVariance(b.combo);
    if (varA != varB) return -varA.compareTo(varB);
    final highA = a.combo.where((g) => (gradePoints[g] ?? 0) >= 4.0).length;
    final highB = b.combo.where((g) => (gradePoints[g] ?? 0) >= 4.0).length;
    return highA.compareTo(highB);
  });

  final max = min(maxResults, candidates.length);
  return candidates.sublist(0, max);
}

// Returns list of Tuple (combo, gpa) using heuristic search
List<Tuple2<List<String>, double>> _buildTargetCombinations(
  int numCourses,
  List<int> cus,
  double targetGpa,
  List<String> availableGrades,
  int count,
) {
  final totalCu = cus.fold<int>(0, (p, e) => p + e);
  List<Tuple2<List<String>, double>> results = [];
  final seen = <String>{};

  double calcGpaCombo(List<String> combo) {
    double total = 0.0;
    for (int i = 0; i < combo.length; i++) {
      total += (gradePoints[combo[i]] ?? 0.0) * cus[i];
    }
    return _truncate(total / totalCu, 2);
  }

  // Helper to add if close
  void tryAdd(List<String> combo) {
    final key = combo.join('|');
    if (seen.contains(key)) return;
    seen.add(key);
    final gpa = calcGpaCombo(combo);
    if ((gpa - targetGpa).abs() <= 0.15) {
      results.add(Tuple2(combo, gpa));
    }
  }

  // start from worst grade and progressively upgrade
  final sorted = List<String>.from(availableGrades);
  sorted.sort((a, b) => (gradePoints[a] ?? 0).compareTo(gradePoints[b] ?? 0));

  // Try combinations with 2..min(4,numCourses) unique grades
  final nUniqueMax = min(numCourses, 4);
  for (int numUnique = 2; numUnique <= nUniqueMax; numUnique++) {
    final combos = _combinations(sorted, numUnique);
    for (final gradeCombo in combos) {
      // cartesian product of gradeCombo repeated numCourses
      _product(List.generate(numCourses, (_) => gradeCombo), (List<String> distribution) {
        tryAdd(distribution);
      });
      if (results.length >= count * 2) break;
    }
    if (results.length >= count * 2) break;
  }

  // If still not enough, try progressive upgrades
  if (results.length < count) {
    for (final base in sorted) {
      final baseCombo = List<String>.filled(numCourses, base);
      tryAdd(baseCombo);
      for (int upgrades = 1; upgrades <= min(3, numCourses); upgrades++) {
        final positions = _combinationsIndex(numCourses, upgrades);
        for (final posSet in positions) {
          for (final upgrade in sorted.where((g) => (gradePoints[g] ?? 0) > (gradePoints[base] ?? 0))) {
            final combo = List<String>.from(baseCombo);
            for (final pos in posSet) {
              combo[pos] = upgrade;
            }
            tryAdd(combo);
            if (results.length >= count) break;
          }
          if (results.length >= count) break;
        }
        if (results.length >= count) break;
      }
      if (results.length >= count) break;
    }
  }

  return results;
}

// Utility: generate combinations of items (choose k)
List<List<T>> _combinations<T>(List<T> items, int k) {
  List<List<T>> out = [];
  void helper(int start, List<T> current) {
    if (current.length == k) {
      out.add(List<T>.from(current));
      return;
    }
    for (int i = start; i < items.length; i++) {
      current.add(items[i]);
      helper(i + 1, current);
      current.removeLast();
    }
  }

  helper(0, []);
  return out;
}

// Utility: product of lists with callback
void _product<T>(List<List<T>> lists, void Function(List<T>) cb) {
  final n = lists.length;
  final idx = List<int>.filled(n, 0);
  if (n == 0) return cb([]);
  while (true) {
    cb(List<T>.generate(n, (i) => lists[i][idx[i]]));
    int pos = n - 1;
    while (pos >= 0) {
      idx[pos]++;
      if (idx[pos] < lists[pos].length) break;
      idx[pos] = 0;
      pos--;
    }
    if (pos < 0) break;
  }
}

// Utility: generate index combinations (choose k positions from n)
List<List<int>> _combinationsIndex(int n, int k) {
  List<List<int>> out = [];
  void helper(int start, List<int> cur) {
    if (cur.length == k) {
      out.add(List<int>.from(cur));
      return;
    }
    for (int i = start; i < n; i++) {
      cur.add(i);
      helper(i + 1, cur);
      cur.removeLast();
    }
  }

  helper(0, []);
  return out;
}

// Small Tuple2 helper
class Tuple2<T1, T2> {
  final T1 item1;
  final T2 item2;
  Tuple2(this.item1, this.item2);
}

