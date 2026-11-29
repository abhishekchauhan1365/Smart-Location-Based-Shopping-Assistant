import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/utils/validators.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';

/// Screen 8: Discover nearby stores via Google Places (Phase 4) or enter a store manually.
class StoreDiscoveryScreen extends StatefulWidget {
  const StoreDiscoveryScreen({super.key});

  @override
  State<StoreDiscoveryScreen> createState() => _StoreDiscoveryScreenState();
}

class _StoreDiscoveryScreenState extends State<StoreDiscoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();

  StoreCategory _storeCategory = StoreCategory.supermarket;
  double _radiusMeters = AppConstants.defaultGeofenceRadiusMeters;

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _handlePlacesSearch() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Google Places nearby store search activates in Phase 4 once your API key is configured.',
        ),
      ),
    );
  }

  void _handleManualSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '"${_nameController.text.trim()}" validated (${_radiusMeters.round()}m radius). '
          'Saving stores to Firestore activates in Phase 3.',
        ),
      ),
    );
    context.push(AppRoutes.storeDetailsPath('preview-store'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add & Discover Stores')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PhaseNoticeBanner(
            title: 'Places Search & Manual Store Entry',
            description:
                'Google Places API search will populate live nearby stores in Phase 4. Manual entry validation is ready below.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _handlePlacesSearch(),
            decoration: InputDecoration(
              labelText: 'Search Nearby Stores (Google Places)',
              hintText: 'e.g., supermarket, pharmacy',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Search Places',
                onPressed: _handlePlacesSearch,
                icon: const Icon(Icons.travel_explore),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Manual Store Entry',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  validator: (value) => AppValidators.requiredText(
                    value,
                    fieldName: 'Store name',
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Store Name',
                    hintText: 'e.g., FreshMart Supermarket',
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _addressController,
                  validator: (value) =>
                      AppValidators.requiredText(value, fieldName: 'Address'),
                  decoration: const InputDecoration(
                    labelText: 'Store Address',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<StoreCategory>(
                  initialValue: _storeCategory,
                  decoration: const InputDecoration(
                    labelText: 'Store Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: StoreCategory.values
                      .map(
                        (cat) => DropdownMenuItem(
                          value: cat,
                          child: Row(
                            children: [
                              Icon(cat.icon, size: 18),
                              const SizedBox(width: 8),
                              Text(cat.label),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _storeCategory = value);
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _latController,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        validator: AppValidators.latitude,
                        decoration: const InputDecoration(
                          labelText: 'Latitude',
                          hintText: 'e.g., 28.6139',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _lngController,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        validator: AppValidators.longitude,
                        decoration: const InputDecoration(
                          labelText: 'Longitude',
                          hintText: 'e.g., 77.2090',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Reminder Radius: ${_radiusMeters.round()} meters',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Slider(
                  value: _radiusMeters,
                  min: AppConstants.minGeofenceRadiusMeters,
                  max: AppConstants.maxGeofenceRadiusMeters,
                  divisions: 39,
                  label: '${_radiusMeters.round()} m',
                  onChanged: (value) => setState(() => _radiusMeters = value),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _handleManualSave,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Validate & Preview Store'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
