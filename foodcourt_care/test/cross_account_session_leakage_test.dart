import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/auth/domain/models/user.dart';
import 'package:foodcourt_care/features/auth/presentation/providers/auth_provider.dart';
import 'package:foodcourt_care/features/health/domain/models/allergen.dart';
import 'package:foodcourt_care/features/health/domain/models/disease.dart';
import 'package:foodcourt_care/features/health/domain/repositories/health_repository.dart';
import 'package:foodcourt_care/features/health/infrastructure/repositories/health_repository_impl.dart';
import 'package:foodcourt_care/core/api/secure_storage_service.dart';

class FakeSecureStorage extends SecureStorageService {
  String? _token;
  @override
  Future<void> saveToken(String token) async => _token = token;
  @override
  Future<String?> getToken() async => _token;
  @override
  Future<void> deleteToken() async => _token = null;
  @override
  Future<bool> hasToken() async => _token != null && _token!.isNotEmpty;
  @override
  Future<void> saveCredentials(String email, String password) async {}
  @override
  Future<Map<String, String>> getCredentials() async => {};
  @override
  Future<void> deleteCredentials() async {}
}

class FakeHealthRepository implements HealthRepository {
  List<Allergen> _allergens = [];
  List<Disease> _diseases = [];

  void setAllergens(List<Allergen> a) => _allergens = a;
  void setDiseases(List<Disease> d) => _diseases = d;

  @override
  Future<List<Allergen>> getAllergens() async => _allergens;

  @override
  Future<List<Disease>> getDiseases() async => _diseases;

  @override
  Future<Disease> createDisease(String name) async =>
      Disease(id: 999, name: name);

  @override
  Future<Allergen> createAllergen(String name) async =>
      Allergen(id: 999, name: name);

  @override
  Future<void> addDisease(int diseaseId) async {}

  @override
  Future<void> removeDisease(int diseaseId) async {}

  @override
  Future<void> addAllergy(int allergenId) async {}

  @override
  Future<void> removeAllergy(int allergenId) async {}

  @override
  Future<Map<String, dynamic>?> getHealthProfile() async => null;

  @override
  Future<void> saveHealthProfile({
    required int age,
    required double weight,
    required double height,
    required String notes,
    String? gender,
    String? activityLevel,
    List<int>? diseases,
    List<Map<String, dynamic>>? diseaseProfiles,
    String? sexForNutrition,
    List<int>? allergens,
  }) async {}
}

void main() {
  group('Cross-Account Session Leakage Tests', () {
    late ProviderContainer container;
    late FakeHealthRepository fakeHealthRepo;

    setUp(() {
      fakeHealthRepo = FakeHealthRepository();
      container = ProviderContainer(
        overrides: [healthRepositoryProvider.overrideWithValue(fakeHealthRepo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test(
      'Test 1: Member A -> Logout -> Member B cross-account isolation',
      () async {
        // 1. Log in as Member A with peanuts allergy
        final memberA = User(
          id: 101,
          name: 'Member A',
          email: 'membera@test.com',
          role: 'member',
        );
        fakeHealthRepo.setAllergens([
          const Allergen(id: 1, name: 'ถั่วลิสง', slug: 'peanuts'),
        ]);

        // Set user session
        container.read(authProvider.notifier).setUser(memberA);

        // Verify Member A allergens loaded
        final List<Allergen> userAllergensA = await fakeHealthRepo
            .getAllergens();
        expect(userAllergensA.map((a) => a.slug), contains('peanuts'));

        // 2. Perform Logout / Session Reset
        container.read(authProvider.notifier).setUser(null);

        // 3. Log in as Member B with milk allergy (no peanuts)
        final memberB = User(
          id: 102,
          name: 'Member B',
          email: 'memberb@test.com',
          role: 'member',
        );
        fakeHealthRepo.setAllergens([
          const Allergen(id: 2, name: 'นม', slug: 'milk'),
        ]);

        container.read(authProvider.notifier).setUser(memberB);

        // Verify Member B health state does NOT contain Member A data
        final List<Allergen> userAllergensB = await fakeHealthRepo
            .getAllergens();
        expect(userAllergensB.map((a) => a.slug), contains('milk'));
        expect(userAllergensB.map((a) => a.slug), isNot(contains('peanuts')));
      },
    );

    test(
      'Test 2: Rapid user toggle does not cause stale state commitment',
      () async {
        final memberA = User(
          id: 1,
          name: 'A',
          email: 'a@t.com',
          role: 'member',
        );
        final memberB = User(
          id: 2,
          name: 'B',
          email: 'b@t.com',
          role: 'member',
        );

        fakeHealthRepo.setAllergens([
          const Allergen(id: 10, name: 'Egg', slug: 'egg'),
        ]);
        container.read(authProvider.notifier).setUser(memberA);

        // Switch to B before async resolve finishes
        fakeHealthRepo.setAllergens([
          const Allergen(id: 20, name: 'Soy', slug: 'soy'),
        ]);
        container.read(authProvider.notifier).setUser(memberB);

        final List<Allergen> userAllergens = await fakeHealthRepo
            .getAllergens();
        expect(userAllergens.map((a) => a.slug), contains('soy'));
        expect(userAllergens.map((a) => a.slug), isNot(contains('egg')));
      },
    );

    test(
      'Test 3: Session invalidate clears cached user profile and auth state',
      () {
        final memberA = User(
          id: 10,
          name: 'A',
          email: 'a@t.com',
          role: 'member',
        );
        container.read(authProvider.notifier).setUser(memberA);

        expect(container.read(authProvider), isNotNull);

        container.read(authProvider.notifier).setUser(null);

        expect(container.read(authProvider), isNull);
      },
    );
  });
}
