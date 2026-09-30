import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../features/admin/presentation/utils/recipe_template_ingredient_options.dart';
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
  List<Map<String, dynamic>> _ingredients = const [];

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

  Future<List<Map<String, dynamic>>> _loadAllIngredients(Dio api) async {
    final ingredientsById = <int, Map<String, dynamic>>{};
    var page = 1;
    var lastPage = 1;

    do {
      final response = await api.get(
        '/admin/ingredients',
        queryParameters: {
          'per_page': 100,
          'sort_by': 'name',
          'sort_dir': 'asc',
          'page': page,
        },
      );
      for (final ingredient in _list(response)) {
        final id = RecipeTemplateIngredientOptions.idOf(ingredient['id']);
        if (id != null) {
          ingredientsById.putIfAbsent(id, () => ingredient);
        }
      }

      final body = response.data;
      final meta = body is Map ? body['meta'] : null;
      lastPage = meta is Map
          ? (RecipeTemplateIngredientOptions.idOf(meta['last_page']) ?? 1)
          : 1;
      page++;
    } while (page <= lastPage);

    return ingredientsById.values.toList(growable: false);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider).dio;
      final results = await Future.wait<dynamic>([
        api.get(
          '/admin/recipe-suggestions/analytics',
          queryParameters: {'days': _days},
        ),
        api.get('/admin/recipe-templates'),
        api.get('/admin/menu-name-aliases'),
        _loadAllIngredients(api),
      ]);
      final analyticsBody = results[0].data;
      if (!mounted) return;
      setState(() {
        _analytics = analyticsBody is Map && analyticsBody['data'] is Map
            ? Map<String, dynamic>.from(analyticsBody['data'] as Map)
            : <String, dynamic>{};
        _templates = _list(results[1]);
        _aliases = _list(results[2]);
        _ingredients = List<Map<String, dynamic>>.from(results[3] as List);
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

  Future<void> _openTemplateDialog([Map<String, dynamic>? existing]) async {
    final editing = existing != null;
    final keyController = TextEditingController(
      text: existing?['key']?.toString(),
    );
    final labelController = TextEditingController(
      text: existing?['label']?.toString(),
    );
    final patternController = TextEditingController(
      text: existing?['name_pattern']?.toString(),
    );
    final aliasesController = TextEditingController(
      text: (existing?['aliases'] as List? ?? const []).join(', '),
    );
    var group = existing?['menu_group']?.toString() ?? 'other';
    final rows = <Map<String, dynamic>>[
      ...(existing?['ingredients'] as List? ?? const []).whereType<Map>().map(
        (row) => {
          'ingredient_id': row['ingredient_id'],
          'quantity': row['quantity']?.toString() ?? '',
          'unit': row['unit']?.toString() ?? 'g',
          if (row['ingredient'] is Map)
            'ingredient': Map<String, dynamic>.from(row['ingredient'] as Map),
        },
      ),
    ];
    if (rows.isEmpty && _ingredients.isNotEmpty) {
      rows.add({
        'ingredient_id': _ingredients.first['id'],
        'quantity': '100',
        'unit': _ingredients.first['base_unit']?.toString() ?? 'g',
      });
    }

    final submitted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text(editing ? 'แก้ไขแม่แบบสูตร' : 'เพิ่มแม่แบบสูตร'),
          content: SizedBox(
            width: 680,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: keyController,
                    enabled: !editing,
                    decoration: const InputDecoration(
                      labelText: 'รหัสแม่แบบ (อังกฤษ ตัวเลข _ หรือ -)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: labelController,
                    decoration: const InputDecoration(labelText: 'ชื่อแม่แบบ'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: group,
                    decoration: const InputDecoration(labelText: 'กลุ่มเมนู'),
                    items: const [
                      DropdownMenuItem(
                        value: 'made_to_order',
                        child: Text('อาหารตามสั่ง'),
                      ),
                      DropdownMenuItem(
                        value: 'curry_rice',
                        child: Text('ข้าวราดแกง'),
                      ),
                      DropdownMenuItem(value: 'other', child: Text('ทั่วไป')),
                    ],
                    onChanged: (value) => group = value ?? 'other',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: patternController,
                    decoration: const InputDecoration(
                      labelText: 'รูปแบบชื่อ เช่น {base}{protein}ผัดกะเพรา',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: aliasesController,
                    decoration: const InputDecoration(
                      labelText: 'ชื่อเรียก/คำค้น คั่นด้วยเครื่องหมายจุลภาค',
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'วัตถุดิบต่อหนึ่งจาน',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _ingredients.isEmpty
                            ? null
                            : () => setDialogState(() {
                                rows.add({
                                  'ingredient_id': _ingredients.first['id'],
                                  'quantity': '100',
                                  'unit':
                                      _ingredients.first['base_unit']
                                          ?.toString() ??
                                      'g',
                                });
                              }),
                        icon: const Icon(Icons.add),
                        label: const Text('เพิ่มวัตถุดิบ'),
                      ),
                    ],
                  ),
                  ...List.generate(rows.length, (index) {
                    final row = rows[index];
                    final ingredientId = RecipeTemplateIngredientOptions.idOf(
                      row['ingredient_id'],
                    );
                    final ingredientOptions =
                        RecipeTemplateIngredientOptions.merge(
                          _ingredients,
                          selectedId: ingredientId,
                          selectedIngredient: row['ingredient'] is Map
                              ? Map<String, dynamic>.from(
                                  row['ingredient'] as Map,
                                )
                              : null,
                        );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: DropdownButtonFormField<int>(
                              key: ValueKey(
                                'ingredient-$index-${row['ingredient_id']}',
                              ),
                              initialValue: ingredientId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'วัตถุดิบ',
                              ),
                              items: ingredientOptions
                                  .map(
                                    (ingredient) => DropdownMenuItem<int>(
                                      value:
                                          RecipeTemplateIngredientOptions.idOf(
                                            ingredient['id'],
                                          )!,
                                      child: Text(
                                        '${ingredient['display_name'] ?? ingredient['name']}',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                row['ingredient_id'] = value;
                                final ingredient = ingredientOptions
                                    .where((item) => item['id'] == value)
                                    .firstOrNull;
                                if (ingredient != null) {
                                  row['unit'] =
                                      ingredient['base_unit']?.toString() ??
                                      'g';
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              initialValue: row['quantity']?.toString(),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'ปริมาณ',
                              ),
                              onChanged: (value) => row['quantity'] = value,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              key: ValueKey(
                                'unit-$index-${row['ingredient_id']}',
                              ),
                              initialValue: row['unit']?.toString(),
                              decoration: const InputDecoration(
                                labelText: 'หน่วย',
                              ),
                              onChanged: (value) => row['unit'] = value,
                            ),
                          ),
                          IconButton(
                            tooltip: 'นำวัตถุดิบออก',
                            onPressed: () =>
                                setDialogState(() => rows.removeAt(index)),
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(editing ? 'บันทึกเป็นเวอร์ชันใหม่' : 'เพิ่มแม่แบบ'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true) {
      final aliases = aliasesController.text
          .split(RegExp(r'[,\n]'))
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList();
      final ingredients = rows
          .map(
            (row) => {
              'ingredient_id': row['ingredient_id'],
              'quantity': double.tryParse(row['quantity']?.toString() ?? ''),
              'unit': row['unit']?.toString().trim(),
            },
          )
          .toList();
      final valid =
          keyController.text.trim().isNotEmpty &&
          labelController.text.trim().isNotEmpty &&
          patternController.text.trim().isNotEmpty &&
          aliases.isNotEmpty &&
          ingredients.isNotEmpty &&
          ingredients.every(
            (row) =>
                row['ingredient_id'] != null &&
                row['quantity'] != null &&
                (row['quantity'] as double) > 0 &&
                row['unit'].toString().isNotEmpty,
          ) &&
          ingredients.map((row) => row['ingredient_id']).toSet().length ==
              ingredients.length;
      if (!valid) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('กรุณากรอกข้อมูลให้ครบ และอย่าเลือกวัตถุดิบซ้ำ'),
            ),
          );
        }
      } else {
        try {
          final data = <String, dynamic>{
            if (!editing) 'key': keyController.text.trim().toLowerCase(),
            'label': labelController.text.trim(),
            'menu_group': group,
            'name_pattern': patternController.text.trim(),
            'aliases': aliases,
            'semantic_tags': existing?['semantic_tags'] ?? <String>[],
            'prefer_minced_pork': existing?['prefer_minced_pork'] == true,
            'ingredients': ingredients,
          };
          final api = ref.read(apiClientProvider).dio;
          if (editing) {
            await api.put(
              '/admin/recipe-templates/${existing['id']}',
              data: data,
            );
          } else {
            await api.post('/admin/recipe-templates', data: data);
          }
          await _load();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  editing
                      ? 'บันทึกการแก้ไขเป็นฉบับร่างเวอร์ชันใหม่แล้ว'
                      : 'เพิ่มแม่แบบฉบับร่างแล้ว',
                ),
              ),
            );
          }
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('บันทึกแม่แบบไม่สำเร็จ: $error')),
            );
          }
        }
      }
    }
    keyController.dispose();
    labelController.dispose();
    patternController.dispose();
    aliasesController.dispose();
  }

  Future<void> _deleteTemplate(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('ลบแม่แบบสูตร?'),
        content: Text(
          'แม่แบบ “${item['label']}” จะถูกซ่อนและเก็บไว้ในประวัติ (Soft Delete)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('ลบแม่แบบ'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(apiClientProvider)
          .dio
          .delete('/admin/recipe-templates/${item['id']}');
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ลบแม่แบบแบบ Soft Delete แล้ว')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('ลบแม่แบบไม่สำเร็จ: $error')));
      }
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

  Widget _buildTemplates() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        child: Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _ingredients.isEmpty
                ? null
                : () => _openTemplateDialog(),
            icon: const Icon(Icons.add),
            label: const Text('เพิ่มแม่แบบสูตร'),
          ),
        ),
      ),
      Expanded(
        child: ListView.builder(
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
                trailing: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (draft)
                      FilledButton.tonal(
                        onPressed: () =>
                            _approve('recipe-templates', item['id'] as int),
                        child: const Text('อนุมัติ'),
                      )
                    else
                      Icon(
                        item['is_active'] == true
                            ? Icons.verified
                            : Icons.archive_outlined,
                        color: item['is_active'] == true
                            ? Colors.green
                            : Colors.grey,
                      ),
                    IconButton(
                      tooltip: 'แก้ไข',
                      onPressed: () => _openTemplateDialog(item),
                      icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                    ),
                    IconButton(
                      tooltip: 'ลบแบบ Soft Delete',
                      onPressed: () => _deleteTemplate(item),
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ],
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
