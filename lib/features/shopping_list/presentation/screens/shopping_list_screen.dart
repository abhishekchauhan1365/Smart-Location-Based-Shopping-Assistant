import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

enum _ListStatusFilter { pending, purchased, all }

/// Screen 6: Live Firestore-backed shopping list with search, status/category filters, and CRUD.
class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  final TextEditingController _searchController = TextEditingController();
  _ListStatusFilter _statusFilter = _ListStatusFilter.pending;
  ShoppingCategory? _selectedCategory;
  String? _selectedStoreId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ShoppingItem> _applyFilters(List<ShoppingItem> items) {
    final query = _searchController.text.trim().toLowerCase();
    return items.where((item) {
      if (_statusFilter == _ListStatusFilter.pending && item.isPurchased) {
        return false;
      }
      if (_statusFilter == _ListStatusFilter.purchased && !item.isPurchased) {
        return false;
      }
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      if (_selectedStoreId != null && item.storeId != _selectedStoreId) {
        return false;
      }
      if (query.isNotEmpty) {
        final inName = item.name.toLowerCase().contains(query);
        final inNotes = item.notes?.toLowerCase().contains(query) ?? false;
        if (!inName && !inNotes) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _confirmDelete(ShoppingItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Item'),
          content: Text('Remove "${item.name}" from your shopping list?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await ref.read(shoppingListControllerProvider.notifier).deleteItem(item);
      if (!mounted) return;
      final res = ref.read(shoppingListControllerProvider);
      if (res.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete item: ${res.error}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _togglePurchased(
    ShoppingItem item,
    List<SavedStore> stores,
  ) async {
    final linkedStore = findStoreById(stores, item.storeId);
    await ref
        .read(shoppingListControllerProvider.notifier)
        .togglePurchased(
          item,
          isPurchased: !item.isPurchased,
          storeName: linkedStore?.name,
        );
    if (!mounted) return;
    final res = ref.read(shoppingListControllerProvider);
    if (res.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update item: ${res.error}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(shoppingItemsProvider);
    final stores = ref.watch(savedStoresProvider).value ?? const <SavedStore>[];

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
              ButtonSegment(value: _ListStatusFilter.all, label: Text('All')),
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
          if (stores.isNotEmpty) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All Stores'),
                    selected: _selectedStoreId == null,
                    onSelected: (_) => setState(() => _selectedStoreId = null),
                  ),
                  const SizedBox(width: 8),
                  ...stores.map(
                    (store) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        avatar: const Icon(Icons.storefront_outlined, size: 16),
                        label: Text(store.name),
                        selected: _selectedStoreId == store.id,
                        onSelected: (selected) {
                          setState(
                            () => _selectedStoreId = selected ? store.id : null,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          itemsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => EmptyStateView(
              icon: Icons.error_outline,
              title: 'Unable to Load Items',
              message: err.toString(),
            ),
            data: (items) {
              final filtered = _applyFilters(items);
              if (filtered.isEmpty) {
                return EmptyStateView(
                  icon: Icons.checklist_rtl_outlined,
                  title: items.isEmpty
                      ? 'Your ${_statusFilter.name} list is empty'
                      : 'No matching items',
                  message: items.isEmpty
                      ? 'Tap "Add Item" to add items with category, quantity, notes, and store links.'
                      : 'Try clearing your search or changing the active category/store filters.',
                  actionLabel: 'Add Item',
                  onAction: () => context.push(AppRoutes.shoppingItemForm),
                );
              }

              return Column(
                children: filtered.map((item) {
                  final linkedStore = findStoreById(stores, item.storeId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ShoppingItemCard(
                      item: item,
                      linkedStore: linkedStore,
                      onTogglePurchased: () => _togglePurchased(item, stores),
                      onEdit: () => context.push(
                        AppRoutes.shoppingItemFormPath(itemId: item.id),
                      ),
                      onDelete: () => _confirmDelete(item),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ShoppingItemCard extends StatelessWidget {
  const _ShoppingItemCard({
    required this.item,
    required this.linkedStore,
    required this.onTogglePurchased,
    required this.onEdit,
    required this.onDelete,
  });

  final ShoppingItem item;
  final SavedStore? linkedStore;
  final VoidCallback onTogglePurchased;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final storeLabel = linkedStore?.name ?? item.storeCategory?.label;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: item.isPurchased,
                onChanged: (_) => onTogglePurchased(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: item.isPurchased
                              ? TextDecoration.lineThrough
                              : null,
                          color: item.isPurchased
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _MetaPill(
                            icon: item.category.icon,
                            label: item.category.label,
                            tint: item.category.accentColor,
                          ),
                          _MetaPill(
                            icon: Icons.numbers_outlined,
                            label: '${item.quantity} ${item.unit}',
                            tint: colors.primary,
                          ),
                          if (storeLabel != null)
                            _MetaPill(
                              icon: Icons.storefront_outlined,
                              label: storeLabel,
                              tint: colors.secondary,
                            ),
                        ],
                      ),
                      if (item.notes != null &&
                          item.notes!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.notes!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit Item',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Delete Item',
                onPressed: onDelete,
                icon: Icon(Icons.delete_outline, size: 20, color: colors.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    required this.tint,
  });

  final IconData icon;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: tint),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tint,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
