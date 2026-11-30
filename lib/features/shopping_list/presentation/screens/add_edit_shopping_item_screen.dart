import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/utils/validators.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

/// Screen 7: Create or edit a shopping item with category, quantity, notes, and store matching.
class AddEditShoppingItemScreen extends ConsumerStatefulWidget {
  const AddEditShoppingItemScreen({
    super.key,
    this.itemId,
    this.preselectedStoreId,
  });

  final String? itemId;
  final String? preselectedStoreId;

  @override
  ConsumerState<AddEditShoppingItemScreen> createState() =>
      _AddEditShoppingItemScreenState();
}

class _AddEditShoppingItemScreenState
    extends ConsumerState<AddEditShoppingItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _unitController = TextEditingController(text: 'pcs');
  final _notesController = TextEditingController();

  ShoppingCategory _category = ShoppingCategory.groceries;
  String? _selectedStoreId;
  StoreCategory? _storeCategory = StoreCategory.supermarket;
  ShoppingItem? _existingItem;
  bool _initialized = false;

  bool get _isEditing => widget.itemId != null && widget.itemId!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _selectedStoreId = widget.preselectedStoreId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _populateIfNeeded(List<ShoppingItem> items) {
    if (_initialized) return;
    _initialized = true;
    if (!_isEditing) return;

    for (final item in items) {
      if (item.id == widget.itemId) {
        _existingItem = item;
        _nameController.text = item.name;
        _quantityController.text = item.quantity.toString();
        _unitController.text = item.unit;
        _notesController.text = item.notes ?? '';
        _category = item.category;
        _selectedStoreId = item.storeId;
        _storeCategory = item.storeCategory;
        break;
      }
    }
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final stores = ref.read(savedStoresProvider).value ?? const <SavedStore>[];
    final linkedStore = findStoreById(stores, _selectedStoreId);

    final item = ShoppingItem(
      id: _existingItem?.id ?? '',
      userId: user.uid,
      name: _nameController.text.trim(),
      category: _category,
      quantity: int.parse(_quantityController.text.trim()),
      unit: _unitController.text.trim().isEmpty
          ? 'pcs'
          : _unitController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      isPurchased: _existingItem?.isPurchased ?? false,
      storeId: _selectedStoreId,
      storeCategory: linkedStore?.category ?? _storeCategory,
      createdAt: _existingItem?.createdAt ?? DateTime.now(),
      purchasedAt: _existingItem?.purchasedAt,
    );

    await ref.read(shoppingListControllerProvider.notifier).saveItem(item);
    if (!mounted) return;

    final result = ref.read(shoppingListControllerProvider);
    if (result.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save item: ${result.error}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? '"${item.name}" updated.'
              : '"${item.name}" added to your shopping list.',
        ),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final items =
        ref.watch(shoppingItemsProvider).value ?? const <ShoppingItem>[];
    _populateIfNeeded(items);

    final stores = ref.watch(savedStoresProvider).value ?? const <SavedStore>[];
    final isSaving = ref.watch(shoppingListControllerProvider).isLoading;

    final validSelectedStoreId =
        findStoreById(stores, _selectedStoreId) != null ? _selectedStoreId : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Shopping Item' : 'Add Shopping Item'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            TextFormField(
              controller: _nameController,
              enabled: !isSaving,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) =>
                  AppValidators.requiredText(value, fieldName: 'Item name'),
              decoration: const InputDecoration(
                labelText: 'Item Name',
                hintText: 'e.g., Milk, Bread, Shampoo',
                prefixIcon: Icon(Icons.shopping_basket_outlined),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<ShoppingCategory>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Item Category',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: ShoppingCategory.values
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Row(
                        children: [
                          Icon(category.icon, size: 18),
                          const SizedBox(width: 8),
                          Text(category.label),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: isSaving
                  ? null
                  : (value) {
                      if (value != null) setState(() => _category = value);
                    },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _quantityController,
                    enabled: !isSaving,
                    keyboardType: TextInputType.number,
                    validator: AppValidators.positiveInt,
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      prefixIcon: Icon(Icons.numbers_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _unitController,
                    enabled: !isSaving,
                    decoration: const InputDecoration(
                      labelText: 'Unit (optional)',
                      hintText: 'pcs, L, kg, pack',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: validSelectedStoreId,
              decoration: const InputDecoration(
                labelText: 'Specific Saved Store (optional)',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Any store matching preferred type'),
                ),
                ...stores.map(
                  (store) => DropdownMenuItem<String?>(
                    value: store.id,
                    child: Text('${store.name} (${store.category.label})'),
                  ),
                ),
              ],
              onChanged: isSaving
                  ? null
                  : (value) {
                      setState(() {
                        _selectedStoreId = value;
                        final chosen = findStoreById(stores, value);
                        if (chosen != null) {
                          _storeCategory = chosen.category;
                        }
                      });
                    },
            ),
            if (stores.isEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: isSaving
                      ? null
                      : () => context.push(AppRoutes.storeDiscovery),
                  icon: const Icon(Icons.add_business_outlined, size: 18),
                  label: const Text('Add a store to link directly'),
                ),
              ),
            const SizedBox(height: 16),
            DropdownButtonFormField<StoreCategory?>(
              initialValue: _storeCategory,
              decoration: const InputDecoration(
                labelText: 'Preferred Store Type',
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
              items: [
                const DropdownMenuItem<StoreCategory?>(
                  value: null,
                  child: Text('Any saved store'),
                ),
                ...StoreCategory.values.map(
                  (storeCat) => DropdownMenuItem<StoreCategory?>(
                    value: storeCat,
                    child: Text(storeCat.label),
                  ),
                ),
              ],
              onChanged: isSaving || validSelectedStoreId != null
                  ? null
                  : (value) => setState(() => _storeCategory = value),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              enabled: !isSaving,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Brand, size, or quantity details',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: isSaving ? null : _handleSave,
              icon: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_isEditing ? 'Update Item' : 'Save Item'),
            ),
          ],
        ),
      ),
    );
  }
}
