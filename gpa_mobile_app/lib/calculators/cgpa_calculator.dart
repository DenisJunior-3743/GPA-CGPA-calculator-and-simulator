import 'dart:math';

double truncateDouble(double value, int places) {
  if (places < 0) throw ArgumentError('places must be >= 0');
  final factor = pow(10, places).toDouble();
  return (value * factor).floorToDouble() / factor;
}

double updateCgpa(double oldCgpa, int oldTotalCu, double newGpa, int newCu, {int decimalPlaces = 2}) {
  if (oldTotalCu < 0 || newCu <= 0) throw ArgumentError('Credit units must be positive (old_total_cu >=0, new_cu >0)');
  final combined = ((oldCgpa * oldTotalCu) + (newGpa * newCu)) / (oldTotalCu + newCu);
  return truncateDouble(combined, decimalPlaces);
}

double requiredGpaForTarget(double oldCgpa, int oldTotalCu, int newCu, double targetCgpa, {int decimalPlaces = 2}) {
  final numerator = targetCgpa * (oldTotalCu + newCu) - (oldCgpa * oldTotalCu);
  final required = numerator / newCu;
  return truncateDouble(required, decimalPlaces);
}
