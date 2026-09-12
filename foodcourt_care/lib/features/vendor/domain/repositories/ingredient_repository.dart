import 'package:dio/dio.dart';
import '../../../../core/api/api_client.dart';
import '../models/ingredient_model.dart';

abstract class IngredientRepository {
  Future<Map<String, dynamic>> getIngredients({
    String? search,
    int? categoryId,
    String? sortBy,
    String? sortDir,
    int page = 1,
    int perPage = 10,
  });

  Future<List<Map<String, dynamic>>> getCategories();

  Future<IngredientModel> createIngredient(
    Map<String, dynamic> data,
    dynamic imageFile,
  );

  Future<IngredientModel> updateIngredient(
    int id,
    Map<String, dynamic> data,
    dynamic imageFile,
  );

  Future<void> deleteIngredient(int id);

  Future<IngredientModel?> lookupIngredient(String name);
}

class IngredientRepositoryImpl implements IngredientRepository {
  final ApiClient _apiClient;
  final String prefix;

  IngredientRepositoryImpl(this._apiClient, {this.prefix = '/vendor'});

  @override
  Future<Map<String, dynamic>> getIngredients({
    String? search,
    int? categoryId,
    String? sortBy,
    String? sortDir,
    int page = 1,
    int perPage = 10,
  }) async {
    try {
      final Map<String, dynamic> queryParams = {
        'page': page,
        'per_page': perPage,
      };
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }
      if (categoryId != null) {
        queryParams['category_id'] = categoryId;
      }
      if (sortBy != null) {
        queryParams['sort_by'] = sortBy;
      }
      if (sortDir != null) {
        queryParams['sort_dir'] = sortDir;
      }

      final response = await _apiClient.dio.get(
        '$prefix/ingredients',
        queryParameters: queryParams,
      );

      final data = response.data;
      final List<dynamic> list = data['data'] ?? [];
      final List<IngredientModel> ingredients = list
          .map((e) => IngredientModel.fromJson(e))
          .toList();

      final meta = data['meta'] ?? {};
      final total = meta['total'] ?? ingredients.length;
      final lastPage = meta['last_page'] ?? 1;

      return {
        'ingredients': ingredients,
        'total': total,
        'last_page': lastPage,
      };
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final response = await _apiClient.dio.get(
        '$prefix/ingredient-categories',
      );
      final data = response.data;
      if (data is List) {
        return data.map((e) => e as Map<String, dynamic>).toList();
      }
      return [];
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<IngredientModel> createIngredient(
    Map<String, dynamic> data,
    dynamic imageFile,
  ) async {
    try {
      final formDataMap = Map<String, dynamic>.from(data);
      if (imageFile != null) {
        if (imageFile is MultipartFile) {
          formDataMap['image_file'] = imageFile;
        } else if (imageFile is String) {
          formDataMap['image_file'] = await MultipartFile.fromFile(imageFile);
        }
      }

      final formData = FormData.fromMap(formDataMap);

      final response = await _apiClient.dio.post(
        '$prefix/ingredients',
        data: formData,
      );

      return IngredientModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<IngredientModel> updateIngredient(
    int id,
    Map<String, dynamic> data,
    dynamic imageFile,
  ) async {
    try {
      final formDataMap = Map<String, dynamic>.from(data);
      formDataMap['_method'] = 'PUT';

      if (imageFile != null) {
        if (imageFile is MultipartFile) {
          formDataMap['image_file'] = imageFile;
        } else if (imageFile is String) {
          formDataMap['image_file'] = await MultipartFile.fromFile(imageFile);
        }
      }

      final formData = FormData.fromMap(formDataMap);

      final response = await _apiClient.dio.post(
        '$prefix/ingredients/$id',
        data: formData,
      );

      return IngredientModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<void> deleteIngredient(int id) async {
    try {
      await _apiClient.dio.delete('$prefix/ingredients/$id');
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }

  @override
  Future<IngredientModel?> lookupIngredient(String name) async {
    try {
      final response = await _apiClient.dio.get(
        '$prefix/ingredients/lookup',
        queryParameters: {'name': name},
      );
      final data = response.data;
      if (data is Map && data['data'] is Map) {
        return IngredientModel.fromJson(
          Map<String, dynamic>.from(data['data'] as Map),
        );
      }
      return null;
    } on DioException catch (e) {
      throw Exception(_apiClient.handleDioError(e));
    }
  }
}
