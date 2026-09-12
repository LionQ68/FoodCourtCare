class PaginatedResponse<T> {
  final List<T> data;
  final int? currentPage;
  final int? lastPage;
  final int? total;

  PaginatedResponse({
    required this.data,
    this.currentPage,
    this.lastPage,
    this.total,
  });

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) {
    final rawData = json['data'] as List<dynamic>? ?? [];
    final items = rawData.map((e) => fromJsonT(e)).toList();

    // Check if pagination meta is nested or flat
    final meta = json['meta'] as Map<String, dynamic>?;
    
    return PaginatedResponse<T>(
      data: items,
      currentPage: json['current_page'] as int? ?? meta?['current_page'] as int?,
      lastPage: json['last_page'] as int? ?? meta?['last_page'] as int?,
      total: json['total'] as int? ?? meta?['total'] as int?,
    );
  }
}
