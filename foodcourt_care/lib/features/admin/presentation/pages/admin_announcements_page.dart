import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/models/admin_announcement.dart';
import '../providers/admin_announcement_provider.dart';

class AdminAnnouncementsPage extends ConsumerWidget {
  const AdminAnnouncementsPage({super.key});

  String _roleLabel(String role) => switch (role) {
    'member' => 'Member',
    'vendor' => 'Vendor',
    _ => 'Member และ Vendor',
  };

  String _date(DateTime? value) {
    if (value == null) return '';
    final date = value.toLocal();
    return '${date.day}/${date.month}/${date.year + 543} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} น.';
  }

  Future<void> _showEditor(
    BuildContext context,
    WidgetRef ref, [
    AdminAnnouncement? item,
  ]) async {
    final title = TextEditingController(text: item?.title ?? '');
    final message = TextEditingController(text: item?.message ?? '');
    var targetRole = item?.targetRole ?? 'all';
    final formKey = GlobalKey<FormState>();
    var saving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: !saving,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Text(item == null ? 'สร้างการแจ้งเตือน' : 'แก้ไขการแจ้งเตือน'),
          content: SizedBox(
            width: 520,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ส่งถึง Role'),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: targetRole,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text('ทั้งหมด (Member และ Vendor)'),
                        ),
                        DropdownMenuItem(
                          value: 'member',
                          child: Text('Member'),
                        ),
                        DropdownMenuItem(
                          value: 'vendor',
                          child: Text('Vendor'),
                        ),
                      ],
                      onChanged: saving
                          ? null
                          : (value) => targetRole = value ?? 'all',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: title,
                      enabled: !saving,
                      maxLength: 150,
                      decoration: const InputDecoration(
                        labelText: 'หัวข้อการแจ้งเตือน',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'กรุณากรอกหัวข้อ'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: message,
                      enabled: !saving,
                      minLines: 4,
                      maxLines: 7,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: 'รายละเอียด',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'กรุณากรอกรายละเอียด'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('ยกเลิก'),
            ),
            FilledButton.icon(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await ref
                            .read(adminAnnouncementProvider.notifier)
                            .save(
                              id: item?.id,
                              targetRole: targetRole,
                              title: title.text,
                              message: message.text,
                            );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                item == null
                                    ? 'ส่งการแจ้งเตือนแล้ว'
                                    : 'บันทึกการแก้ไขแล้ว',
                              ),
                            ),
                          );
                        }
                      } catch (error) {
                        setDialogState(() => saving = false);
                        if (context.mounted) {
                          final text = ref
                              .read(adminAnnouncementProvider.notifier)
                              .errorMessage(error);
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(text)));
                        }
                      }
                    },
              icon: saving
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(item == null ? 'ส่งประกาศ' : 'บันทึก'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    message.dispose();
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AdminAnnouncement item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('ลบการแจ้งเตือน?'),
        content: const Text(
          'รายการจะถูกลบแบบ Soft Delete ผู้รับจะไม่เห็นประกาศนี้ และคุณสามารถกู้คืนได้ภายหลัง',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(adminAnnouncementProvider.notifier).delete(item.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcements = ref.watch(adminAnnouncementProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'จัดการการแจ้งเตือน',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'โหลดใหม่',
            onPressed: () =>
                ref.read(adminAnnouncementProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        onPressed: () => _showEditor(context, ref),
        icon: const Icon(Icons.add_alert_outlined),
        label: const Text('สร้างการแจ้งเตือน'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(adminAnnouncementProvider.notifier).refresh(),
        child: announcements.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            children: [
              const SizedBox(height: 160),
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'โหลดข้อมูลการแจ้งเตือนไม่สำเร็จ',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  ref
                      .read(adminAnnouncementProvider.notifier)
                      .errorMessage(error),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: FilledButton.tonalIcon(
                  onPressed: () =>
                      ref.read(adminAnnouncementProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('โหลดข้อมูลอีกครั้ง'),
                ),
              ),
            ],
          ),
          data: (items) => ListView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 96),
            children: [
              const Text(
                'ประกาศที่คุณสร้าง',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'ส่งข่าวสารให้ Member, Vendor หรือทั้งสองกลุ่ม รายการที่ลบจะแสดงแบบจางและกู้คืนได้',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),
              if (items.isEmpty)
                const Card(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(48),
                    child: Column(
                      children: [
                        Icon(Icons.notifications_none, size: 48),
                        SizedBox(height: 12),
                        Text('ยังไม่มีประกาศที่คุณสร้าง'),
                      ],
                    ),
                  ),
                )
              else
                ...items.map(
                  (item) => Opacity(
                    opacity: item.isDeleted ? 0.45 : 1,
                    child: Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: item.isDeleted
                                  ? Colors.grey.shade200
                                  : AppTheme.primaryColor.withValues(
                                      alpha: 0.12,
                                    ),
                              child: Icon(
                                item.isDeleted
                                    ? Icons.notifications_off_outlined
                                    : Icons.campaign_outlined,
                                color: item.isDeleted
                                    ? Colors.grey
                                    : AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        item.title,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          _roleLabel(item.targetRole),
                                        ),
                                      ),
                                      if (item.isDeleted)
                                        const Chip(
                                          visualDensity: VisualDensity.compact,
                                          label: Text('ลบแล้ว'),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(item.message),
                                  const SizedBox(height: 12),
                                  Text(
                                    '${_date(item.updatedAt ?? item.createdAt)} • ผู้รับ ${item.recipientCount} คน',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (item.isDeleted)
                              TextButton.icon(
                                onPressed: () async {
                                  await ref
                                      .read(adminAnnouncementProvider.notifier)
                                      .restore(item.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('กู้คืนการแจ้งเตือนแล้ว'),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.restore),
                                label: const Text('กู้คืน'),
                              )
                            else
                              PopupMenuButton<String>(
                                tooltip: 'จัดการ',
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _showEditor(context, ref, item);
                                  } else if (value == 'delete') {
                                    _delete(context, ref, item);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: ListTile(
                                      leading: Icon(Icons.edit_outlined),
                                      title: Text('แก้ไข'),
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: ListTile(
                                      leading: Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                      title: Text(
                                        'ลบ',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
