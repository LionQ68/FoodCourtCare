import 'package:flutter/material.dart';

import '../../../../core/utils/fuzzy_matcher.dart';
import '../../../../theme/app_theme.dart';

class SearchableHealthChips<T> extends StatefulWidget {
  const SearchableHealthChips({
    super.key,
    required this.items,
    required this.labelOf,
    required this.isSelected,
    required this.onSelectionChanged,
    required this.onCreate,
    required this.searchHint,
    required this.addLabel,
    this.onClearAll,
    this.selectedColor = AppTheme.primaryColor,
  });

  final List<T> items;
  final String Function(T item) labelOf;
  final bool Function(T item) isSelected;
  final void Function(T item, bool selected) onSelectionChanged;
  final Future<T?> Function(String name) onCreate;
  final String searchHint;
  final String addLabel;
  final VoidCallback? onClearAll;
  final Color selectedColor;

  @override
  State<SearchableHealthChips<T>> createState() =>
      _SearchableHealthChipsState<T>();
}

class _SearchableHealthChipsState<T> extends State<SearchableHealthChips<T>> {
  final _searchController = TextEditingController();
  bool _isCreating = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createItem() async {
    final name = _searchController.text.trim();
    if (name.isEmpty || _isCreating) return;

    setState(() => _isCreating = true);
    try {
      final item = await widget.onCreate(name);
      if (!mounted || item == null) return;
      widget.onSelectionChanged(item, true);
      _searchController.clear();
      setState(() {});
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text;
    final selectedItems = widget.items.where(widget.isSelected).toList();
    final filteredItems = widget.items
        .where(
          (item) =>
              !widget.isSelected(item) &&
              FuzzyMatcher.matches(query, widget.labelOf(item)),
        )
        .toList();
    final hasExactMatch = widget.items.any(
      (item) =>
          FuzzyMatcher.normalize(widget.labelOf(item)) ==
          FuzzyMatcher.normalize(query),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedItems.isNotEmpty) ...[
          Row(
            children: [
              const Expanded(
                child: Text(
                  'รายการที่เลือก (กด × เพื่อนำออก)',
                  style: TextStyle(
                    color: AppTheme.textDarkGray,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  if (widget.onClearAll != null) {
                    widget.onClearAll!();
                    return;
                  }
                  for (final item in selectedItems) {
                    widget.onSelectionChanged(item, false);
                  }
                },
                child: Text(
                  'นำออกทั้งหมด',
                  style: TextStyle(
                    color: widget.selectedColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: selectedItems.map((item) {
              return InputChip(
                label: Text(widget.labelOf(item)),
                onDeleted: () => widget.onSelectionChanged(item, false),
                deleteIcon: const Icon(Icons.close_rounded, size: 18),
                deleteIconColor: widget.selectedColor,
                backgroundColor: widget.selectedColor.withValues(alpha: 0.1),
                side: BorderSide(
                  color: widget.selectedColor.withValues(alpha: 0.3),
                ),
                labelStyle: TextStyle(
                  color: widget.selectedColor,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (!hasExactMatch) _createItem();
          },
          decoration: InputDecoration(
            hintText: widget.searchHint,
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppTheme.primaryColor,
            ),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'ล้างคำค้นหา',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppTheme.primaryColor,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (filteredItems.isEmpty && query.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'ไม่พบรายการที่ใกล้เคียง',
              style: TextStyle(color: AppTheme.textMediumGray, fontSize: 13),
            ),
          ),
        if (filteredItems.isNotEmpty)
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: filteredItems.map((item) {
              final selected = widget.isSelected(item);
              return ChoiceChip(
                label: Text(widget.labelOf(item)),
                selected: selected,
                onSelected: (value) => widget.onSelectionChanged(item, value),
                selectedColor: widget.selectedColor.withValues(alpha: 0.12),
                checkmarkColor: widget.selectedColor,
                labelStyle: TextStyle(
                  color: selected
                      ? widget.selectedColor
                      : AppTheme.textMediumGray,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: selected
                        ? widget.selectedColor
                        : const Color(0xFFE2E8F0),
                    width: selected ? 1.5 : 1,
                  ),
                ),
              );
            }).toList(),
          ),
        if (query.trim().isNotEmpty && !hasExactMatch) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _isCreating ? null : _createItem,
            icon: _isCreating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_rounded),
            label: Text('${widget.addLabel} “${query.trim()}”'),
          ),
        ],
      ],
    );
  }
}
