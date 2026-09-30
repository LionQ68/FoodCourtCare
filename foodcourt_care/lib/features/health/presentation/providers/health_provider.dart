import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/models/allergen.dart';
import '../../domain/models/disease.dart';
import '../../infrastructure/repositories/health_repository_impl.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../menu/presentation/providers/recommendations_provider.dart';
import '../../../dashboard/presentation/providers/nutrition_dashboard_provider.dart';

class HealthOnboardingState {
  final double? height;
  final double? weight;
  final DateTime? birthday;
  final String gender;
  final String activityLevel;
  final List<Disease> selectedDiseases;
  final String ckdStage;
  final String ckdAlbuminuriaStage;
  final String dialysisStatus;
  final double? budget;
  final List<Allergen> selectedAllergens;
  final String healthGoal;
  final String dietaryPreferences;
  final bool isLoading;

  HealthOnboardingState({
    this.height,
    this.weight,
    this.birthday,
    this.gender = 'prefer_not_to_say',
    this.activityLevel = 'moderately_active',
    this.selectedDiseases = const [],
    this.ckdStage = 'unknown',
    this.ckdAlbuminuriaStage = 'unknown',
    this.dialysisStatus = 'none',
    this.budget,
    this.selectedAllergens = const [],
    this.healthGoal = '',
    this.dietaryPreferences = '',
    this.isLoading = false,
  });

  HealthOnboardingState copyWith({
    double? height,
    double? weight,
    DateTime? birthday,
    String? gender,
    String? activityLevel,
    List<Disease>? selectedDiseases,
    String? ckdStage,
    String? ckdAlbuminuriaStage,
    String? dialysisStatus,
    double? budget,
    List<Allergen>? selectedAllergens,
    String? healthGoal,
    String? dietaryPreferences,
    bool? isLoading,
  }) {
    return HealthOnboardingState(
      height: height ?? this.height,
      weight: weight ?? this.weight,
      birthday: birthday ?? this.birthday,
      gender: gender ?? this.gender,
      activityLevel: activityLevel ?? this.activityLevel,
      selectedDiseases: selectedDiseases ?? this.selectedDiseases,
      ckdStage: ckdStage ?? this.ckdStage,
      ckdAlbuminuriaStage: ckdAlbuminuriaStage ?? this.ckdAlbuminuriaStage,
      dialysisStatus: dialysisStatus ?? this.dialysisStatus,
      budget: budget ?? this.budget,
      selectedAllergens: selectedAllergens ?? this.selectedAllergens,
      healthGoal: healthGoal ?? this.healthGoal,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class HealthOnboardingNotifier extends Notifier<HealthOnboardingState> {
  @override
  HealthOnboardingState build() {
    return HealthOnboardingState();
  }

  void updateStep1({
    required double height,
    required double weight,
    required DateTime birthday,
    required String gender,
    required String activityLevel,
    required List<Disease> diseases,
    String ckdStage = 'unknown',
    String ckdAlbuminuriaStage = 'unknown',
    String dialysisStatus = 'none',
    required double budget,
  }) {
    state = state.copyWith(
      height: height,
      weight: weight,
      birthday: birthday,
      gender: gender,
      activityLevel: activityLevel,
      selectedDiseases: diseases,
      ckdStage: ckdStage,
      ckdAlbuminuriaStage: ckdAlbuminuriaStage,
      dialysisStatus: dialysisStatus,
      budget: budget,
    );
  }

  void updateStep2({
    required List<Allergen> allergens,
    required String healthGoal,
    required String dietaryPreferences,
  }) {
    state = state.copyWith(
      selectedAllergens: allergens,
      healthGoal: healthGoal,
      dietaryPreferences: dietaryPreferences,
    );
  }

  Future<Disease> createDisease(String name) async {
    final disease = await ref
        .read(healthRepositoryProvider)
        .createDisease(name);
    ref.invalidate(diseasesProvider);
    return disease;
  }

  Future<Allergen> createAllergen(String name) async {
    final allergen = await ref
        .read(healthRepositoryProvider)
        .createAllergen(name);
    ref.invalidate(allergensProvider);
    return allergen;
  }

  Future<bool> saveProfile() async {
    state = state.copyWith(isLoading: true);
    final repository = ref.read(healthRepositoryProvider);
    final user = ref.read(authProvider);
    try {
      final birthdayStr = state.birthday != null
          ? "${state.birthday!.year}-${state.birthday!.month.toString().padLeft(2, '0')}-${state.birthday!.day.toString().padLeft(2, '0')}"
          : '';

      // Serialize extra profile information to notes
      final notesJson = {
        'birthday': birthdayStr,
        'budget': state.budget,
        'health_goal': state.healthGoal,
        'dietary_preferences': state.dietaryPreferences,
        'diseases': state.selectedDiseases.map((d) => d.id).toList(),
        'allergens': state.selectedAllergens.map((a) => a.id).toList(),
      };

      int age = 30;
      if (state.birthday != null) {
        final now = DateTime.now();
        age = now.year - state.birthday!.year;
        if (now.month < state.birthday!.month ||
            (now.month == state.birthday!.month &&
                now.day < state.birthday!.day)) {
          age--;
        }
      }

      // 1. Save main health profile (automatically calculates BMI and syncs diseases/allergens on backend)
      final serializedNotes = jsonEncode(notesJson);
      await repository.saveHealthProfile(
        age: age,
        weight: state.weight ?? 60.0,
        height: state.height ?? 170.0,
        notes: serializedNotes,
        gender: state.gender,
        sexForNutrition: ['male', 'female'].contains(state.gender)
            ? state.gender
            : 'unspecified',
        activityLevel: state.activityLevel,
        diseases: state.selectedDiseases.map((d) => d.id).toList(),
        diseaseProfiles: state.selectedDiseases.map((disease) {
          final isKidney = disease.slug == 'kidney';
          return <String, dynamic>{
            'disease_id': disease.id,
            if (isKidney) ...{
              'stage_system': 'KDIGO_2024',
              'stage_code': state.ckdStage,
              'secondary_stage_code': state.ckdAlbuminuriaStage,
              'dialysis_status': state.dialysisStatus,
            },
          };
        }).toList(),
        allergens: state.selectedAllergens.map((a) => a.id).toList(),
      );

      // Save locally to Hive box to bypass backend profile_photo/notes serialization bugs
      final box = Hive.box('user_health_profile_box');
      if (user != null) {
        await box.put('notes_${user.id}', serializedNotes);
      }

      state = state.copyWith(isLoading: false);
      // Invalidate health profile cache so details updates instantly
      ref.invalidate(healthProfileProvider);
      ref.invalidate(recommendationsProvider);
      ref.invalidate(homeRecommendationGroupsProvider);
      ref.invalidate(nutritionDashboardProvider);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false);
      return false;
    }
  }
}

final healthOnboardingProvider =
    NotifierProvider<HealthOnboardingNotifier, HealthOnboardingState>(() {
      return HealthOnboardingNotifier();
    });

final diseasesProvider = FutureProvider<List<Disease>>((ref) {
  final repository = ref.watch(healthRepositoryProvider);
  return repository.getDiseases();
});

final allergensProvider = FutureProvider<List<Allergen>>((ref) {
  final repository = ref.watch(healthRepositoryProvider);
  return repository.getAllergens();
});

final healthProfileProvider = FutureProvider<Map<String, dynamic>?>((
  ref,
) async {
  final user = ref.watch(authProvider);
  if (user == null) return null;
  final repository = ref.watch(healthRepositoryProvider);
  final profile = await repository.getHealthProfile();
  if (profile == null) return null;

  try {
    final box = Hive.box('user_health_profile_box');
    final localNotes = box.get('notes_${user.id}') as String?;
    if (localNotes != null) {
      final Map<String, dynamic> enriched = Map.from(profile);
      enriched['notes'] = localNotes;
      return enriched;
    }
  } catch (_) {}

  return profile;
});
