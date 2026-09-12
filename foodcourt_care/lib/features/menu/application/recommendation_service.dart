import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/models/vendor_menu.dart';
import '../domain/repositories/recommendation_repository.dart';
import '../infrastructure/repositories/recommendation_repository_impl.dart';

class RecommendationService {
  final RecommendationRepository _repository;

  RecommendationService(this._repository);

  Future<List<VendorMenu>> getRecommendations() => _repository.getRecommendations();
  Future<List<VendorMenu>> getHealthRecommendations() => _repository.getHealthRecommendations();
  Future<List<VendorMenu>> getBmiRecommendations() => _repository.getBmiRecommendations();
  Future<List<VendorMenu>> getDiseaseRecommendations() => _repository.getDiseaseRecommendations();
}

final recommendationServiceProvider = Provider<RecommendationService>((ref) {
  final repository = ref.watch(recommendationRepositoryProvider);
  return RecommendationService(repository);
});
