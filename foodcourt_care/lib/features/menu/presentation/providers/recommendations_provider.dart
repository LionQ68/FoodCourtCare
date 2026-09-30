import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../application/recommendation_service.dart';
import '../../domain/models/home_recommendation_groups.dart';
import '../../domain/models/vendor_menu.dart';
import '../../infrastructure/repositories/recommendation_repository_impl.dart';

final recommendationsProvider = FutureProvider<List<VendorMenu>>((ref) async {
  // Watch auth state to trigger refetch on auth changes
  final authUser = ref.watch(authProvider);
  final capturedUserId = authUser?.id;
  if (capturedUserId == null) {
    return [];
  }
  final service = ref.watch(recommendationServiceProvider);

  List<VendorMenu> result = [];

  try {
    final list = await service.getDiseaseRecommendations();
    final hasSpecificDisease = list.any(
      (item) =>
          item.recommendationReason != null &&
          !item.recommendationReason!.contains('โรคประจำตัว'),
    );

    if (hasSpecificDisease) {
      result = list;
    } else {
      result = await service.getRecommendations();
    }
  } catch (_) {
    try {
      result = await service.getRecommendations();
    } catch (_) {
      result = [];
    }
  }

  // In-flight user ID guard: Discard response if current user ID changed while request was in-flight
  final currentUserId = ref.read(authProvider)?.id;
  if (capturedUserId != currentUserId) {
    throw Exception(
      'Stale recommendation request discarded due to user session switch',
    );
  }

  return result;
});

final homeRecommendationGroupsProvider = FutureProvider<HomeRecommendationGroups>((
  ref,
) async {
  final authUser = ref.watch(authProvider);
  final capturedUserId = authUser?.id;
  if (capturedUserId == null) {
    return const HomeRecommendationGroups();
  }
  final repo = ref.watch(recommendationRepositoryProvider);

  final groups = await repo.getHomeRecommendationGroups(userId: capturedUserId);

  final currentUserId = ref.read(authProvider)?.id;
  if (capturedUserId != currentUserId) {
    throw Exception(
      'Stale home recommendation request discarded due to user session switch',
    );
  }

  return groups;
});
