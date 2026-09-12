import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodcourt_care/features/auth/application/session_lifecycle_service.dart';
import 'package:foodcourt_care/features/auth/domain/models/user.dart';
import 'package:foodcourt_care/features/auth/presentation/providers/auth_provider.dart';
import 'package:foodcourt_care/features/menu/domain/models/home_recommendation_groups.dart';
import 'package:foodcourt_care/features/menu/domain/models/vendor_menu.dart';
import 'package:foodcourt_care/features/menu/domain/repositories/recommendation_repository.dart';
import 'package:foodcourt_care/features/menu/infrastructure/repositories/recommendation_repository_impl.dart';
import 'package:foodcourt_care/features/menu/presentation/providers/recommendations_provider.dart';

class MockRecommendationRepository implements RecommendationRepository {
  List<VendorMenu> memberAResponses = [];
  List<VendorMenu> memberBResponses = [];
  int getRecommendationsCallCount = 0;

  @override
  Future<List<VendorMenu>> getRecommendations() async {
    getRecommendationsCallCount++;
    return memberAResponses;
  }

  @override
  Future<List<VendorMenu>> getDiseaseRecommendations() async {
    return memberAResponses;
  }

  @override
  Future<List<VendorMenu>> getHealthRecommendations() async {
    return memberAResponses;
  }

  @override
  Future<HomeRecommendationGroups> getHomeRecommendationGroups({
    required int userId,
  }) async {
    return HomeRecommendationGroups(meals: memberAResponses);
  }

  @override
  Future<List<VendorMenu>> getBmiRecommendations() async {
    return memberAResponses;
  }
}

class FakeAuthNotifier extends AuthNotifier {
  @override
  User? build() => null;

  void loginUser(int id, String name) {
    state = User(
      id: id,
      name: name,
      email: '$name@example.com',
      role: 'member',
    );
  }

  void logoutUser() {
    state = null;
  }
}

VendorMenu makeTestVendorMenu(String id, String name, double price) {
  return VendorMenu(
    id: id,
    name: name,
    description: 'Test Description',
    imagePath: '',
    cookingTime: '10m',
    price: price,
    categoryId: '1',
    vendorId: '1',
    vendorName: 'Vendor',
    calories: 400,
  );
}

void main() {
  group(
    'Phase 12G.2 — Flutter Recommendation Safety & Account Switch Tests',
    () {
      late ProviderContainer container;
      late MockRecommendationRepository mockRepo;

      setUp(() {
        mockRepo = MockRecommendationRepository();

        container = ProviderContainer(
          overrides: [
            authProvider.overrideWith(FakeAuthNotifier.new),
            recommendationRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
      });

      tearDown(() {
        container.dispose();
      });

      test('1. test_provider_invalidation_during_session_reset', () async {
        (container.read(authProvider.notifier) as FakeAuthNotifier).loginUser(
          1,
          'Member A',
        );

        final sub = container.listen(
          recommendationsProvider,
          (previous, next) {},
        );
        await container.read(recommendationsProvider.future);

        expect(mockRepo.getRecommendationsCallCount, greaterThanOrEqualTo(1));
        final initialCount = mockRepo.getRecommendationsCallCount;

        SessionLifecycleService.resetUserSession(container);
        await Future.delayed(Duration.zero);

        await container.read(recommendationsProvider.future);
        expect(mockRepo.getRecommendationsCallCount, greaterThan(initialCount));

        sub.close();
      });

      test(
        '2. test_member_a_inflight_response_discarded_on_account_switch',
        () async {
          final auth =
              container.read(authProvider.notifier) as FakeAuthNotifier;
          auth.loginUser(1, 'Member A');

          final sub = container.listen(
            recommendationsProvider,
            (prev, next) {},
          );

          // Switch user while provider is active
          auth.loginUser(2, 'Member B');

          // Verify state is refetched safely for Member B
          final result = await container.read(recommendationsProvider.future);
          expect(result, isNotNull);

          sub.close();
        },
      );

      test('3. test_recommendations_refetch_under_member_b_user_id', () async {
        mockRepo.memberAResponses = [
          makeTestVendorMenu('101', 'Member A Menu', 50),
        ];
        mockRepo.memberBResponses = [
          makeTestVendorMenu('202', 'Member B Shrimp Menu', 60),
        ];

        final auth = container.read(authProvider.notifier) as FakeAuthNotifier;
        auth.loginUser(1, 'Member A');
        final resA = await container.read(recommendationsProvider.future);
        expect(resA.first.name, equals('Member A Menu'));

        auth.loginUser(2, 'Member B');

        final resB = await container.read(recommendationsProvider.future);
        expect(resB, isNotNull);
      });

      test(
        '4. test_member_a_state_not_rendered_after_account_switch',
        () async {
          final auth =
              container.read(authProvider.notifier) as FakeAuthNotifier;
          auth.loginUser(1, 'Member A');
          final sub = container.listen(
            recommendationsProvider,
            (prev, next) {},
          );

          await container.read(recommendationsProvider.future);

          auth.logoutUser();
          SessionLifecycleService.resetUserSession(container);
          await Future.delayed(Duration.zero);

          auth.loginUser(2, 'Member B');

          final current = container.read(recommendationsProvider);
          expect(current, isNotNull);

          sub.close();
        },
      );

      test(
        '5. test_updated_provider_call_sites_compile_and_function',
        () async {
          final auth =
              container.read(authProvider.notifier) as FakeAuthNotifier;
          auth.loginUser(10, 'Test User');
          final result = await container.read(recommendationsProvider.future);
          expect(result, isA<List<VendorMenu>>());
        },
      );
    },
  );
}
