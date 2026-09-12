import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../theme/app_theme.dart';

class RecipeSuggestionsPage extends ConsumerStatefulWidget {
  const RecipeSuggestionsPage({super.key});

  @override
  ConsumerState<RecipeSuggestionsPage> createState() =>
      _RecipeSuggestionsPageState();
}

class _RecipeSuggestionsPageState extends ConsumerState<RecipeSuggestionsPage> {
  bool _loading = true;
  String? _error;
  int _days = 30;
  Map<String, dynamic> _analytics = const {};
  List<Map<String, dynamic>> _templates = const [];
  List<Map<String, dynamic>> _aliases = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _list(dynamic response) {
    final body = response.data;
    final raw = body is Map ? body['data'] : body;
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider).dio;
      final results = await Future.wait([
        api.get(
          '/admin/recipe-suggestions/analytics',
          queryParameters: {'days': _days},
        ),
        api.get('/admin/recipe-templates'),
        api.get('/admin/menu-name-aliases'),
      ]);
      final analyticsBody = results[0].data;
      if (!mounted) return;
      setState(() {
        _analytics = analyticsBody is Map && analyticsBody['data'] is Map
            ? Map<String, dynamic>.from(analyticsBody['data'] as Map)
            : <String, dynamic>{};
        _templates = _list(results[1]);
        _aliases = _list(results[2]);
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _approve(String type, int id) async {
    try {
      await ref
          .read(apiClientProvider)
          .dio
          .patch(
            '/admin/$type/$id/approve',
            data: {'review_note': 'ตรวจสอบและอนุมัติผ่านหน้าแอดมิน'},
          );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('อนุมัติไม่สำเร็จ: $error')));
      }
    }
  }

  Future<void> _createAlias() async {
    final aliasController = TextEditingController();
    final canonicalController = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('เพิ่มชื่อพ้องฉบับร่าง'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: aliasController,
                decoration: const InputDecoration(
                  labelText: 'คำที่ผู้ใช้อาจพิมพ์ เช่น กระเพราะ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: canonicalController,
                decoration: const InputDecoration(
                  labelText: 'คำมาตรฐาน เช่น กะเพรา',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('สร้างฉบับร่าง'),
          ),
        ],
      ),
    );
    if (submitted != true ||
        aliasController.text.trim().isEmpty ||
        canonicalController.text.trim().isEmpty) {
      return;
    }
    try {
      await ref
          .read(apiClientProvider)
          .dio
          .post(
            '/admin/menu-name-aliases',
            data: {
              'alias': aliasController.text.trim(),
              'canonical_term': canonicalController.text.trim(),
              'term_type': 'spelling',
            },
          );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เพิ่มชื่อพ้องไม่สำเร็จ: $error')),
        );
      }
    } finally {
      aliasController.dispose();
      canonicalController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('ระบบคาดเดาสูตรอาหาร'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('โหลดข้อมูลไม่สำเร็จ\n$_error'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _load, child: const Text('ลองใหม่')),
                ],
              ),
            )
          : DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  const Material(
                    color: Colors.white,
                    child: TabBar(
                      tabs: [
                        Tab(text: 'ภาพรวม'),
                        Tab(text: 'แม่แบบสูตร'),
                        Tab(text: 'ชื่อพ้อง'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildAnalytics(),
                        _buildTemplates(),
                        _buildAliases(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildAnalytics() {
    final cards = <(String, dynamic, IconData)>[
      ('ครั้งที่คาดเดา', _analytics['suggestions'] ?? 0, Icons.auto_awesome),
      (
        'เลือกเมนูใกล้เคียง',
        _analytics['candidate_selected'] ?? 0,
        Icons.check_circle_outline,
      ),
      (
        'ไม่พบเมนูใกล้เคียง',
        _analytics['no_similar_menu'] ?? 0,
        Icons.help_outline,
      ),
      ('บันทึกเป็นสูตรจริง', _analytics['saved'] ?? 0, Icons.save_outlined),
      (
        'อัตราการเลือก',
        '${_analytics['selection_rate'] ?? 0}%',
        Icons.touch_app_outlined,
      ),
      ('อัตราการบันทึก', '${_analytics['save_rate'] ?? 0}%', Icons.trending_up),
    ];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('7 วัน')),
              ButtonSegment(value: 30, label: Text('30 วัน')),
              ButtonSegment(value: 90, label: Text('90 วัน')),
            ],
            selected: {_days},
            onSelectionChanged: (value) {
              _days = value.first;
              _load();
            },
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900 ? 3 : 2;
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2.4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: cards
                  .map(
                    (card) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(card.$3, color: AppTheme.primaryColor),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(card.$1),
                                  Text(
                                    '${card.$2}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        _rankedList(
          'ชื่อที่ยังจับคู่ไม่ได้บ่อย',
          _analytics['top_unmatched_names'],
          'menu_name',
        ),
        _rankedList(
          'ตัวเลือกที่ร้านเลือกบ่อย',
          _analytics['top_selected_candidates'],
          'candidate_key',
        ),
      ],
    );
  }

  Widget _rankedList(String title, dynamic raw, String key) {
    final rows = raw is List ? raw.whereType<Map>().toList() : const <Map>[];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            ...rows.map(
              (row) => ListTile(
                dense: true,
                title: Text('${row[key] ?? '-'}'),
                trailing: Text('${row['total'] ?? 0} ครั้ง'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplates() => ListView.builder(
    padding: const EdgeInsets.all(24),
    itemCount: _templates.length,
    itemBuilder: (context, index) {
      final item = _templates[index];
      final draft = item['status'] == 'draft';
      return Card(
        child: ListTile(
          leading: const Icon(
            Icons.restaurant_menu,
            color: AppTheme.primaryColor,
          ),
          title: Text('${item['label']} (${item['key']})'),
          subtitle: Text(
            '${_groupLabel(item['menu_group'])} • เวอร์ชัน ${item['version']} • ${item['status']} • วัตถุดิบ ${(item['ingredients'] as List?)?.length ?? 0} รายการ',
          ),
          trailing: draft
              ? FilledButton.tonal(
                  onPressed: () =>
                      _approve('recipe-templates', item['id'] as int),
                  child: const Text('อนุมัติ'),
                )
              : Icon(
                  item['is_active'] == true
                      ? Icons.verified
                      : Icons.archive_outlined,
                  color: item['is_active'] == true ? Colors.green : Colors.grey,
                ),
        ),
      );
    },
  );

  String _groupLabel(dynamic group) => switch (group) {
    'made_to_order' => 'อาหารตามสั่ง',
    'curry_rice' => 'ข้าวราดแกง',
    _ => 'ทั่วไป',
  };

  Widget _buildAliases() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        child: Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _createAlias,
            icon: const Icon(Icons.add),
            label: const Text('เพิ่มชื่อพ้อง'),
          ),
        ),
      ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: _aliases.length,
          itemBuilder: (context, index) {
            final item = _aliases[index];
            final draft = item['status'] == 'draft';
            return Card(
              child: ListTile(
                leading: const Icon(
                  Icons.spellcheck,
                  color: AppTheme.primaryColor,
                ),
                title: Text('${item['alias']} → ${item['canonical_term']}'),
                subtitle: Text(
                  'เวอร์ชัน ${item['version']} • ${item['status']}',
                ),
                trailing: draft
                    ? FilledButton.tonal(
                        onPressed: () =>
                            _approve('menu-name-aliases', item['id'] as int),
                        child: const Text('อนุมัติ'),
                      )
                    : Icon(
                        item['is_active'] == true
                            ? Icons.verified
                            : Icons.archive_outlined,
                        color: item['is_active'] == true
                            ? Colors.green
                            : Colors.grey,
                      ),
              ),
            );
          },
        ),
      ),
    ],
  );
}
