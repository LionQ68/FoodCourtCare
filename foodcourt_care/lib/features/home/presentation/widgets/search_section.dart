import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../widgets/search_bar_widget.dart';
import '../../../menu/presentation/providers/menu_provider.dart';

class SearchSection extends ConsumerWidget {
  const SearchSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: SearchBarWidget(
        onChanged: (value) {
          ref.read(searchQueryProvider.notifier).setQuery(value);
        },
        onFilterTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ระบบตัวกรองจะเปิดให้บริการเร็วๆ นี้!'),
              duration: Duration(seconds: 1),
            ),
          );
        },
      ),
    );
  }
}
