/// TIPP/CLTI product line identifiers used by `termType` rows and on-prem
/// `TermType` / `TypeOfCover` payloads.
abstract final class TipTermType {
  /// Accident and Dismemberment Security Scheme (ADSS).
  static const int adss = 1;

  /// Agricultural Producers' Protection Plan (AP3).
  static const int ap3 = 2;

  /// Loan Repayment Protection Plan (LRPP).
  static const int lrpp = 3;

  /// All known term-type values.
  static const List<int> values = <int>[adss, ap3, lrpp];

  /// Returns `true` when [termType] is one of [values].
  static bool isKnown(int termType) => values.contains(termType);
}
