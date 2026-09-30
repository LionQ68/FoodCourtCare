class AdminAnnouncement {
  final int id;
  final String targetRole;
  final String title;
  final String message;
  final int recipientCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  const AdminAnnouncement({
    required this.id,
    required this.targetRole,
    required this.title,
    required this.message,
    required this.recipientCount,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  factory AdminAnnouncement.fromJson(Map<String, dynamic> json) {
    return AdminAnnouncement(
      id: int.tryParse(json['id'].toString()) ?? 0,
      targetRole: json['target_role']?.toString() ?? 'all',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      recipientCount:
          int.tryParse(json['recipient_count']?.toString() ?? '') ?? 0,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      deletedAt: DateTime.tryParse(json['deleted_at']?.toString() ?? ''),
    );
  }
}
