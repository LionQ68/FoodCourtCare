class Allergen {
  final int id;
  final String name;
  final String? slug;

  const Allergen({
    required this.id,
    required this.name,
    this.slug,
  });

  factory Allergen.fromJson(Map<String, dynamic> json) {
    return Allergen(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
    };
  }
}
