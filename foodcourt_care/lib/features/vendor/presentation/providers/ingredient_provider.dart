import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/models/ingredient_model.dart';
import '../../domain/repositories/ingredient_repository.dart';

final ingredientRepositoryProvider = Provider<IngredientRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final user = ref.watch(authProvider);
  final isAdmin = user?.role.toLowerCase() == 'admin';
  final prefix = isAdmin ? '/admin' : '/vendor';
  return IngredientRepositoryImpl(apiClient, prefix: prefix);
});

class IngredientState {
  final List<IngredientModel> ingredients;
  final List<Map<String, dynamic>> categories;
  final bool isLoading;
  final String? errorMessage;
  final int page;
  final int lastPage;
  final int total;
  final String search;
  final int? categoryId;
  final String sortBy;
  final String sortDir;

  IngredientState({
    this.ingredients = const [],
    this.categories = const [],
    this.isLoading = false,
    this.errorMessage,
    this.page = 1,
    this.lastPage = 1,
    this.total = 0,
    this.search = '',
    this.categoryId,
    this.sortBy = 'name',
    this.sortDir = 'asc',
  });

  IngredientState copyWith({
    List<IngredientModel>? ingredients,
    List<Map<String, dynamic>>? categories,
    bool? isLoading,
    String? errorMessage,
    int? page,
    int? lastPage,
    int? total,
    String? search,
    int? categoryId,
    String? sortBy,
    String? sortDir,
    bool clearCategory = false,
  }) {
    return IngredientState(
      ingredients: ingredients ?? this.ingredients,
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      page: page ?? this.page,
      lastPage: lastPage ?? this.lastPage,
      total: total ?? this.total,
      search: search ?? this.search,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      sortBy: sortBy ?? this.sortBy,
      sortDir: sortDir ?? this.sortDir,
    );
  }
}

class IngredientNotifier extends Notifier<IngredientState> {
  int _fetchGeneration = 0;

  @override
  IngredientState build() {
    Future.microtask(() {
      fetchCategories();
      fetchIngredients();
    });
    return IngredientState();
  }

  IngredientRepository get _repository =>
      ref.read(ingredientRepositoryProvider);

  Future<void> fetchCategories() async {
    try {
      final list = await _repository.getCategories();
      state = state.copyWith(categories: list);
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> fetchIngredients() async {
    final generation = ++_fetchGeneration;
    state = state.copyWith(isLoading: true);
    try {
      final result = await _repository.getIngredients(
        search: state.search,
        categoryId: state.categoryId,
        sortBy: state.sortBy,
        sortDir: state.sortDir,
        page: state.page,
      );

      if (generation != _fetchGeneration) return;

      state = state.copyWith(
        ingredients: result['ingredients'] as List<IngredientModel>,
        total: result['total'] as int,
        lastPage: result['last_page'] as int,
        isLoading: false,
      );
    } catch (e) {
      if (generation != _fetchGeneration) return;

      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void setSearch(String query) {
    state = state.copyWith(search: query, page: 1);
    fetchIngredients();
  }

  void setCategory(int? catId) {
    if (catId == null) {
      state = state.copyWith(page: 1, clearCategory: true);
    } else {
      state = state.copyWith(categoryId: catId, page: 1);
    }
    fetchIngredients();
  }

  void setSort(String sortBy, String sortDir) {
    state = state.copyWith(sortBy: sortBy, sortDir: sortDir, page: 1);
    fetchIngredients();
  }

  void setPage(int page) {
    state = state.copyWith(page: page);
    fetchIngredients();
  }

  Future<void> create(Map<String, dynamic> data, dynamic imageFile) async {
    state = state.copyWith(isLoading: true);
    try {
      await _repository.createIngredient(data, imageFile);
      state = state.copyWith(page: 1);
      await fetchIngredients();
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<void> update(
    int id,
    Map<String, dynamic> data,
    dynamic imageFile,
  ) async {
    state = state.copyWith(isLoading: true);
    try {
      await _repository.updateIngredient(id, data, imageFile);
      await fetchIngredients();
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<void> delete(int id) async {
    state = state.copyWith(isLoading: true);
    try {
      await _repository.deleteIngredient(id);
      await fetchIngredients();
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<IngredientModel?> lookup(String name) async {
    try {
      return await _repository.lookupIngredient(name);
    } catch (e) {
      return null;
    }
  }
}

final ingredientProvider =
    NotifierProvider<IngredientNotifier, IngredientState>(
      IngredientNotifier.new,
    );
