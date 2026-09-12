import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/core/utils/fuzzy_matcher.dart';

void main() {
  test('matches Thai and English substrings', () {
    expect(FuzzyMatcher.matches('เบาหวาน', 'โรคเบาหวาน (Diabetes)'), isTrue);
    expect(FuzzyMatcher.matches('diabetes', 'โรคเบาหวาน (Diabetes)'), isTrue);
  });

  test('matches a small typo but rejects unrelated text', () {
    expect(FuzzyMatcher.matches('Diabete', 'Diabetes'), isTrue);
    expect(FuzzyMatcher.matches('เบาหวาม', 'โรคเบาหวาน'), isTrue);
    expect(FuzzyMatcher.matches('กุ้ง', 'นม (Milk)'), isFalse);
  });
}
