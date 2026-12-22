/// Splits [total] into integer parts proportional to [weights] using the
/// largest-remainder method.
///
/// Every part is rounded down; the leftover units are handed out one by one to
/// the entries with the largest remainder. **Ties go to the entry that appears
/// first in [weights]**, so the result is always the same for the same input.
///
/// The returned parts always sum to exactly [total]. Entries with weight 0
/// always receive 0.
///
/// Throws [ArgumentError] when [total] is negative, [weights] is empty, any
/// weight is negative, or the weights sum to zero.
List<int> allocateLargestRemainder(int total, List<int> weights) {
  if (total < 0) {
    throw ArgumentError.value(total, 'total', 'must be >= 0');
  }
  if (weights.isEmpty) {
    throw ArgumentError.value(weights, 'weights', 'must not be empty');
  }
  var weightSum = 0;
  for (final weight in weights) {
    if (weight < 0) {
      throw ArgumentError.value(
        weights,
        'weights',
        'must not contain negatives',
      );
    }
    weightSum += weight;
  }
  if (weightSum <= 0) {
    throw ArgumentError.value(weights, 'weights', 'must sum to more than 0');
  }

  final bigTotal = BigInt.from(total);
  final bigSum = BigInt.from(weightSum);
  final parts = List<int>.filled(weights.length, 0);
  final remainders = List<int>.filled(weights.length, 0);
  var assigned = 0;
  for (var i = 0; i < weights.length; i++) {
    final product = bigTotal * BigInt.from(weights[i]);
    final quotient = product ~/ bigSum;
    parts[i] = quotient.toInt();
    remainders[i] = (product - quotient * bigSum).toInt();
    assigned += parts[i];
  }

  final leftover = total - assigned;
  if (leftover > 0) {
    final order = List<int>.generate(weights.length, (i) => i)
      ..sort((a, b) {
        final byRemainder = remainders[b].compareTo(remainders[a]);
        return byRemainder != 0 ? byRemainder : a.compareTo(b);
      });
    for (var k = 0; k < leftover; k++) {
      parts[order[k]] += 1;
    }
  }
  return parts;
}
