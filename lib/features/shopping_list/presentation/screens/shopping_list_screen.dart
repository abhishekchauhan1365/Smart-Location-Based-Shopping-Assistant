import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';

enum _ListStatusFilter { pending, purchased, all }

/// Screen 6: Filterable shopping list screen with category chips and quick item creation.
class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final TextEditingController _searchController = TextEditingController();
  _ListStatusFilter _statusFilter = _ListStatusFilter.pending;
  ShoppingCategory? _selectedCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping List'),
        actions: [
          IconButton(
            tooltip: 'Add Item',
            onPressed: () => context.push(AppRoutes.shoppingItemForm),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'shopping_list_add_fab',
        onPressed: () => context.push(AppRoutes.shoppingItemForm),
        tooltip: 'Add Shopping Item',
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search shopping items...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<_ListStatusFilter>(
            segments: const [
              ButtonSegment(
                value: _ListStatusFilter.pending,
                label: Text('Pending'),
              ),
              ButtonSegment(
                value: _ListStatusFilter.purchased,
                label: Text('Purchased'),
              ),
              ButtonSegment(
                value: _ListStatusFilter.all,
                label: Text('All'),
              ),
            ],
            selected: {_statusFilter},
            onSelectionChanged: (selection) {
              setState(() => _statusFilter = selection.first);
            },
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All Categories'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                ...ShoppingCategory.values.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(category.icon, size: 16),
                      label: Text(category.label),
                      selected: _selectedCategory == category,
                      onSelected: (selected) {
                        setState(
                          () => _selectedCategory = selected ? category : null,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          EmptyStateView(
            icon: Icons.checklist_rtl_outlined,
            title: _selectedCategory == null
                ? 'Your ${_statusFilter.name} list is empty'
                : 'No ${_selectedCategory!.label.toLowerCase()} items',
            message:
                'Tap "Add Item" to configure an item with category, quantity, notes, and store matching. Firestore persistence connects in Phase 3.',
            actionLabel: 'Add Item',
            onAction: () => context.push(AppRoutes.shoppingItemForm),
          ),
        ],
      ),
    );
  }
}
