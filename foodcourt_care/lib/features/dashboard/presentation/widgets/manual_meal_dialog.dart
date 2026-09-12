import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/api/api_client.dart';
import '../providers/nutrition_dashboard_provider.dart';

const _mealNames = {
  'Breakfast': 'มื้อเช้า',
  'Lunch': 'มื้อกลางวัน',
  'Dinner': 'มื้อเย็น',
  'Snack': 'ของว่าง / อื่นๆ',
};
const _metrics = [
  ('energy', 'พลังงาน', 'kcal', Color(0xFFF58B1F)),
  ('protein', 'โปรตีน', 'g', Color(0xFF3B82F6)),
  ('carbohydrate', 'คาร์โบไฮเดรต', 'g', Color(0xFFF59E0B)),
  ('fat', 'ไขมัน', 'g', Color(0xFF10B981)),
  ('sugar', 'น้ำตาล', 'g', Color(0xFFEC4899)),
  ('sodium', 'โซเดียม', 'mg', Color(0xFF6B7280)),
];

Future<void> showManualMeals(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const ManualMealsDialog(),
);

class ManualMealsDialog extends ConsumerStatefulWidget {
  const ManualMealsDialog({super.key});
  @override
  ConsumerState<ManualMealsDialog> createState() => _ManualMealsState();
}

class _ManualMealsState extends ConsumerState<ManualMealsDialog> {
  DateTime _date = DateTime.now();
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ref
          .read(apiClientProvider)
          .dio
          .get(
            '/dashboard/manual-meals',
            queryParameters: {'date': DateFormat('yyyy-MM-dd').format(_date)},
          );
      if (mounted && token == _request) {
        setState(() => _items = response.data['data'] as List);
      }
    } catch (_) {
      if (mounted && token == _request) {
        setState(() => _error = 'โหลดบันทึกไม่สำเร็จ กรุณาลองอีกครั้ง');
      }
    } finally {
      if (mounted && token == _request) setState(() => _loading = false);
    }
  }

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ManualMealEditor(date: _date, item: item),
    );
    if (changed == true && mounted) {
      await _load();
      if (mounted) {
        await ref.read(nutritionDashboardProvider.notifier).fetchDashboard();
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    title: const Text('อาหารจากที่อื่น · บันทึกเอง'),
    content: SizedBox(
      width: 560,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'เลือกวันที่เพื่อเพิ่มหรือจัดการรายการอาหารที่รับประทานจากที่อื่น',
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month),
              label: Text(DateFormat('dd/MM/yyyy').format(_date)),
              onPressed: () async {
                final day = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (day != null && mounted) {
                  setState(() => _date = day);
                  await _load();
                }
              },
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              TextButton(onPressed: _load, child: Text(_error!))
            else if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('ยังไม่มีบันทึกในวันที่เลือก'),
              )
            else
              ..._items.map((raw) {
                final item = Map<String, dynamic>.from(raw as Map);
                return Card(
                  color: const Color(0xFFF9FAFB),
                  elevation: 0,
                  child: ListTile(
                    title: Text(item['name'].toString()),
                    subtitle: Text(
                      '${_mealNames[item['meal_type']]} • ${item['quantity']} จาน\nอาหารจากที่อื่น · บันทึกเอง',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _edit(item),
                  ),
                );
              }),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('ปิด'),
      ),
      FilledButton.icon(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('บันทึกอาหาร'),
      ),
    ],
  );
}

class ManualMealEditor extends ConsumerStatefulWidget {
  final DateTime date;
  final Map<String, dynamic>? item;
  const ManualMealEditor({super.key, required this.date, this.item});
  @override
  ConsumerState<ManualMealEditor> createState() => _ManualMealEditorState();
}

class _ManualMealEditorState extends ConsumerState<ManualMealEditor> {
  final _search = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  final _note = TextEditingController();
  late DateTime _date;
  String _type = 'Lunch';
  Map<String, dynamic>? _selected;
  List<dynamic> _results = [];
  bool _busy = false, _searching = false, _more = false;
  int _page = 1, _token = 0;
  String? _error;
  late final String _key;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    final r = Random.secure();
    final bytes = List<int>.generate(16, (_) => r.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    _key =
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
    _date = widget.date;
    if (widget.item != null) {
      _selected = widget.item;
      _quantity.text = widget.item!['quantity'].toString();
      _note.text = widget.item!['note']?.toString() ?? '';
      _type = widget.item!['meal_type'].toString();
      _date = DateTime.parse(widget.item!['eaten_on'].toString());
    } else {
      _find();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  void _scheduleSearch(String _) {
    _searchDebounce?.cancel();
    _token++;
    setState(() {
      _searching = true;
      _results = [];
      _more = false;
      _error = null;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 300), _find);
  }

  void _searchNow() {
    _searchDebounce?.cancel();
    _find();
  }

  Future<void> _find({bool more = false}) async {
    final token = ++_token;
    final page = more ? _page + 1 : 1;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final response = await ref
          .read(apiClientProvider)
          .dio
          .get(
            '/dashboard/manual-meals/menus',
            queryParameters: {'q': _search.text.trim(), 'page': page},
          );
      if (!mounted || token != _token) return;
      setState(() {
        _results = more
            ? [..._results, ...response.data['data']]
            : response.data['data'] as List;
        _page = page;
        _more = response.data['has_more'] == true;
      });
    } catch (_) {
      if (mounted && token == _token) {
        setState(() => _error = 'ค้นหาไม่สำเร็จ กรุณาลองใหม่');
      }
    } finally {
      if (mounted && token == _token) setState(() => _searching = false);
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    final qty = double.tryParse(_quantity.text);
    if (_selected == null ||
        qty == null ||
        !qty.isFinite ||
        qty <= 0 ||
        qty > 100 ||
        !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(_quantity.text)) {
      setState(
        () => _error =
            'เลือกเมนูและกรอกจำนวน 0.01–100 จาน (ทศนิยมไม่เกิน 2 ตำแหน่ง)',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final body = {
        'eaten_on': DateFormat('yyyy-MM-dd').format(_date),
        'meal_type': _type,
        'quantity': qty,
        'note': _note.text.trim(),
      };
      final dio = ref.read(apiClientProvider).dio;
      if (widget.item == null) {
        await dio.post(
          '/dashboard/manual-meals',
          data: {...body, 'menu_id': _selected!['id'], 'request_key': _key},
        );
      } else {
        await dio.put(
          '/dashboard/manual-meals/${widget.item!['id']}',
          data: body,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'บันทึกไม่สำเร็จ กรุณาตรวจสอบข้อมูลและลองอีกครั้ง',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('ลบบันทึกอาหารนี้?'),
        content: const Text('โภชนาการของรายการนี้จะถูกนำออกจากยอดรวม'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(apiClientProvider)
          .dio
          .delete('/dashboard/manual-meals/${widget.item!['id']}');
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() => _error = 'ลบไม่สำเร็จ กรุณาลองใหม่');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: Text(
        widget.item == null ? 'บันทึกอาหารจากที่อื่น' : 'แก้ไขบันทึกอาหาร',
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_selected == null) ...[
                TextField(
                  controller: _search,
                  onChanged: _scheduleSearch,
                  onSubmitted: (_) => _searchNow(),
                  decoration: InputDecoration(
                    labelText: 'ค้นหาชื่อเมนู',
                    hintText: 'เช่น ข้าวผัดหมู',
                    suffixIcon: IconButton(
                      onPressed: _searchNow,
                      icon: const Icon(Icons.search),
                    ),
                  ),
                ),
                if (_searching) const LinearProgressIndicator(),
                if (!_searching && _results.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('ไม่พบเมนู ลองค้นหาชื่ออาหารใกล้เคียง'),
                  ),
                ..._results.map((raw) {
                  final item = Map<String, dynamic>.from(raw as Map);
                  final url = item['image_url']?.toString() ?? '';
                  return ListTile(
                    leading: url.startsWith('http')
                        ? Image.network(
                            url,
                            width: 42,
                            height: 42,
                            fit: BoxFit.cover,
                            webHtmlElementStrategy:
                                WebHtmlElementStrategy.prefer,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.restaurant),
                          )
                        : const Icon(Icons.restaurant),
                    title: Text(item['name'].toString()),
                    subtitle: Text(
                      '${item['nutrition_snapshot']['energy']} kcal / จาน',
                    ),
                    onTap: () => setState(() => _selected = item),
                  );
                }),
                if (_more)
                  TextButton(
                    onPressed: _searching ? null : () => _find(more: true),
                    child: const Text('โหลดเพิ่มเติม'),
                  ),
              ] else ...[
                Text(
                  _selected!['name'].toString(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (widget.item == null)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _selected = null),
                    child: const Text('เปลี่ยนเมนู'),
                  ),
                const Text(
                  'ค่าประมาณจากเมนูในระบบ สูตรและปริมาณจริงอาจแตกต่างกัน',
                  style: TextStyle(color: Color(0xFF9A5410)),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () async {
                          final day = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (day != null && mounted) {
                            setState(() => _date = day);
                          }
                        },
                  icon: const Icon(Icons.calendar_month),
                  label: Text(DateFormat('dd/MM/yyyy').format(_date)),
                ),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'มื้ออาหาร'),
                  items: _mealNames.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: _busy ? null : (v) => setState(() => _type = v!),
                ),
                TextField(
                  controller: _quantity,
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'จำนวนจาน',
                    hintText: 'เช่น 0.5, 1, 1.5',
                  ),
                ),
                const SizedBox(height: 14),
                const Text('โภชนาการรวมตามจำนวนที่รับประทาน'),
                ..._metrics.map((m) {
                  final snapshot = _selected!['nutrition_snapshot'] as Map;
                  final qty = double.tryParse(_quantity.text) ?? 0;
                  final value =
                      (snapshot[m.$1] as num).toDouble() *
                      (qty.isFinite && qty > 0 ? qty : 0);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Icon(Icons.circle, size: 8, color: m.$4),
                        const SizedBox(width: 8),
                        Expanded(child: Text(m.$2)),
                        Text(
                          '${value.toStringAsFixed(1)} ${m.$3}',
                          style: TextStyle(
                            color: m.$4,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                TextField(
                  controller: _note,
                  enabled: !_busy,
                  maxLength: 1000,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'หมายเหตุ (ไม่บังคับ)',
                  ),
                ),
              ],
              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.item != null)
          TextButton(
            onPressed: _busy ? null : _delete,
            child: const Text('ลบบันทึก', style: TextStyle(color: Colors.red)),
          ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          onPressed: _busy || _selected == null ? null : _save,
          child: Text(_busy ? 'กำลังบันทึก…' : 'บันทึก'),
        ),
      ],
    ),
  );
}
