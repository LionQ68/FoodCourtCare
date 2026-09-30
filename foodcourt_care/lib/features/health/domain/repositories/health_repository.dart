import '../models/disease.dart';
import '../models/allergen.dart';

abstract class HealthRepository {
  Future<List<Disease>> getDiseases();
  Future<List<Allergen>> getAllergens();
  Future<Disease> createDisease(String name);
  Future<Allergen> createAllergen(String name);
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
  });
  Future<void> addDisease(int diseaseId);
  Future<void> removeDisease(int diseaseId);
  Future<void> addAllergy(int allergenId);
  Future<void> removeAllergy(int allergenId);
  Future<Map<String, dynamic>?> getHealthProfile();
}
