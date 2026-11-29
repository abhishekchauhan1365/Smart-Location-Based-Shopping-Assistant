import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/utils/validators.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';

/// Screen 7: Validated form for creating or editing a shopping item and its store association.
class AddEditShoppingItemScreen extends StatefulWidget {
  const AddEditShoppingItemScreen({super.key, this.itemId});

  final String? itemId;

  @override
  State<AddEditShoppingItemScreen> createState() =>
      _AddEditShoppingItemScreenState();
}

class _AddEditShoppingItemScreenState extends State<AddEditShoppingItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _unitController = TextEditingController(text: 'pcs');
  final _notesController = TextEditingController();

  ShoppingCategory _category = ShoppingCategory.groceries;
  StoreCategory? _storeCategory = StoreCategory.supermarket;

  bool get _isEditing => widget.itemId != null && widget.itemId!.isNotEmpty;

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '"${_nameController.text.trim()}" passed validation. '
          'Saving to Firestore will be enabled in Phase 3.',
        ),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Shopping Item' : 'Add Shopping Item'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const PhaseNoticeBanner(
              title: 'Phase 1 Form Validation Active',
              description:
                  'All fields and categories are configured. Cloud Firestore item storage activates in Phase 3.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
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
              onChanged: (value) {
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
                    decoration: const InputDecoration(
                      labelText: 'Unit (optional)',
                      hintText: 'pcs, L, kg, pack',
                    ),
                  ),
                ),
              ],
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
                  child: Text('Any matching saved store'),
                ),
                ...StoreCategory.values.map(
                  (storeCat) => DropdownMenuItem<StoreCategory?>(
                    value: storeCat,
                    child: Text(storeCat.label),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _storeCategory = value),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Brand, size, or quantity details',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _handleSave,
              icon: const Icon(Icons.check),
              label: Text(_isEditing ? 'Update Item' : 'Save Item'),
            ),
          ],
        ),
      ),
    );
  }
}
