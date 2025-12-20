import 'dart:math';
import '../models/course.dart';

const Map<String, double> gradePoints = {
  "A": 5.0,
  "B+": 4.5,
  "B": 4.0,
  "C+": 3.5,
  "C": 3.0,
  "D+": 2.5,
  "D": 2.0,
  "F": 0.0,
};

/// Computes the GPA as total grade points divided by total credit units.
///
/// By default this returns the full double precision result (no rounding).
/// To request rounding to a specific number of decimal places, pass
/// `decimalPlaces` (e.g. 2 or 5). Returning an unrounded double allows the
/// UI to format the value precisely using `toStringAsFixed` without loss of
/// intermediate precision.
double computeGpa(List<Course> courses, {int? decimalPlaces}) {
  if (courses.isEmpty) return 0.0;
  double totalPoints = 0.0;
  int totalCu = 0;
  for (final c in courses) {
    if (c.creditUnits <= 0) throw ArgumentError('Credit units must be positive integers.');
    final letter = c.grade.trim().toUpperCase();
    if (!gradePoints.containsKey(letter)) throw ArgumentError('Unknown grade letter: ${c.grade}');
    final gp = gradePoints[letter]!;
    totalPoints += gp * c.creditUnits;
    totalCu += c.creditUnits;
  }

  final raw = totalCu > 0 ? totalPoints / totalCu : 0.0;

  if (decimalPlaces == null) return raw;

  final factor = pow(10, decimalPlaces).toDouble();
  return ((raw * factor).truncateToDouble()) / factor;
}

/// Truncates [value] to [decimals] decimal places without rounding.
double truncateDouble(double value, int decimals) {
  if (decimals < 0) return value;
  final factor = pow(10, decimals).toDouble();
  return (value * factor).truncateToDouble() / factor;
}

