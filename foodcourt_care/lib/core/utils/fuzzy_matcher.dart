class FuzzyMatcher {
  const FuzzyMatcher._();

  static bool matches(String query, String candidate) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return true;

    final normalizedCandidate = normalize(candidate);
    if (normalizedCandidate.contains(normalizedQuery)) return true;
    if (_containsClose(normalizedQuery, normalizedCandidate)) return true;

    final queryTokens = _tokens(query);
    final candidateTokens = _tokens(candidate);
    for (final queryToken in queryTokens) {
      for (final candidateToken in candidateTokens) {
        if (candidateToken.contains(queryToken) ||
            _isClose(queryToken, candidateToken)) {
          return true;
        }
      }
    }

    return _isClose(normalizedQuery, normalizedCandidate);
  }

  static bool _containsClose(String query, String candidate) {
    if (query.isEmpty || candidate.length < query.length) return false;

    for (var start = 0; start <= candidate.length - query.length; start++) {
      final segment = candidate.substring(start, start + query.length);
      if (_isClose(query, segment)) return true;
    }

    return false;
  }

  static String normalize(String value) {
    return value.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9\u0E00-\u0E7F]+'),
      '',
    );
  }

  static List<String> _tokens(String value) {
    return value
        .trim()
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9\u0E00-\u0E7F]+'))
        .where((token) => token.isNotEmpty)
        .toList();
  }

  static bool _isClose(String left, String right) {
    if (left.isEmpty || right.isEmpty) return false;
    final longest = left.length > right.length ? left.length : right.length;
    final allowance = longest <= 4 ? 1 : (longest * 0.3).floor().clamp(1, 3);
    return _levenshtein(left, right) <= allowance;
  }

  static int _levenshtein(String left, String right) {
    if (left == right) return 0;
    if (left.isEmpty) return right.length;
    if (right.isEmpty) return left.length;

    var previous = List<int>.generate(right.length + 1, (index) => index);
    for (var i = 1; i <= left.length; i++) {
      final current = List<int>.filled(right.length + 1, 0)..[0] = i;
      for (var j = 1; j <= right.length; j++) {
        final substitutionCost =
            left.codeUnitAt(i - 1) == right.codeUnitAt(j - 1) ? 0 : 1;
        current[j] = [
          current[j - 1] + 1,
          previous[j] + 1,
          previous[j - 1] + substitutionCost,
        ].reduce((value, element) => value < element ? value : element);
      }
      previous = current;
    }

    return previous[right.length];
  }
}
