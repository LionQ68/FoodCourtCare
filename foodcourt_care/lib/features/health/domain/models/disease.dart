class Disease {
  final int id;
  final String name;
  final String? description;
  final String slug;

  const Disease({
    required this.id,
    required this.name,
    this.description,
    this.slug = '',
  });

  factory Disease.fromJson(Map<String, dynamic> json) {
    return Disease(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      slug: json['slug']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'description': description, 'slug': slug};
  }
}
