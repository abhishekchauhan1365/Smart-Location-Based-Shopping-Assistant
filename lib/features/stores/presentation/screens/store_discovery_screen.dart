import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/constants/app_constants.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/services/places_service.dart';
import 'package:smart_shopping_assistant/core/utils/geo_distance.dart';
import 'package:smart_shopping_assistant/core/utils/validators.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/location/application/location_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

/// Screen 8: Discover nearby stores via Google Places API or save/edit stores using GPS or manual coordinates.
class StoreDiscoveryScreen extends ConsumerStatefulWidget {
  const StoreDiscoveryScreen({super.key, this.editStoreId});

  final String? editStoreId;

  @override
  ConsumerState<StoreDiscoveryScreen> createState() =>
      _StoreDiscoveryScreenState();
}

class _StoreDiscoveryScreenState extends ConsumerState<StoreDiscoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();

  StoreCategory _storeCategory = StoreCategory.supermarket;
  double _radiusMeters = AppConstants.defaultGeofenceRadiusMeters;
  String? _selectedPlaceId;
  SavedStore? _existingStore;
  bool _initialized = false;

  bool _isSearchingPlaces = false;
  String? _placesError;
  List<PlaceSearchResult> _placeResults = const <PlaceSearchResult>[];

  bool get _isEditing =>
      widget.editStoreId != null && widget.editStoreId!.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _populateIfNeeded(List<SavedStore> stores, UserPreferences prefs) {
    if (_initialized) return;
    _initialized = true;

    if (_isEditing) {
      final found = findStoreById(stores, widget.editStoreId);
      if (found != null) {
        _existingStore = found;
        _nameController.text = found.name;
        _addressController.text = found.address;
        _latController.text = found.latitude.toString();
        _lngController.text = found.longitude.toString();
        _storeCategory = found.category;
        _selectedPlaceId = found.placeId;
        _radiusMeters = found.radiusMeters.clamp(
          AppConstants.minGeofenceRadiusMeters,
          AppConstants.maxGeofenceRadiusMeters,
        );
        return;
      }
    }

    _radiusMeters = prefs.defaultRadiusMeters.clamp(
      AppConstants.minGeofenceRadiusMeters,
      AppConstants.maxGeofenceRadiusMeters,
    );
  }

  Future<void> _fillFromCurrentGps() async {
    final pos = await ref
        .read(currentPositionProvider.notifier)
        .detectCurrentPosition();
    if (!mounted) return;
    final posState = ref.read(currentPositionProvider);
    if (pos == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            posState.error?.toString() ?? 'Unable to capture GPS location.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    setState(() {
      _latController.text = pos.latitude.toStringAsFixed(6);
      _lngController.text = pos.longitude.toStringAsFixed(6);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Filled coordinates from current GPS fix.')),
    );
  }

  Future<void> _runPlacesSearch({required bool nearby}) async {
    setState(() {
      _isSearchingPlaces = true;
      _placesError = null;
    });

    try {
      final apiConfig = await ref.read(apiConfigProvider.future);
      var pos = ref.read(currentPositionProvider).value;
      pos ??= await ref
          .read(currentPositionProvider.notifier)
          .detectCurrentPosition();

      final placesService = ref.read(placesServiceProvider);
      final List<PlaceSearchResult> results;

      if (nearby) {
        if (pos == null) {
          throw const PlacesApiException(
            'Current GPS location is required to find nearby stores.',
          );
        }
        results = await placesService.searchNearby(
          apiKey: apiConfig.placesApiKey,
          latitude: pos.latitude,
          longitude: pos.longitude,
        );
      } else {
        final query = _searchController.text.trim();
        if (query.isEmpty) {
          setState(() {
            _isSearchingPlaces = false;
            _placeResults = const <PlaceSearchResult>[];
          });
          return;
        }
        results = await placesService.searchText(
          apiKey: apiConfig.placesApiKey,
          query: query,
          biasLat: pos?.latitude,
          biasLng: pos?.longitude,
        );
      }

      if (!mounted) return;
      setState(() {
        _placeResults = results;
        _isSearchingPlaces = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _placesError = e.toString();
        _placeResults = const <PlaceSearchResult>[];
        _isSearchingPlaces = false;
      });
    }
  }

  void _applyPlaceToForm(PlaceSearchResult place) {
    setState(() {
      _nameController.text = place.name;
      _addressController.text = place.address;
      _latController.text = place.latitude.toStringAsFixed(6);
      _lngController.text = place.longitude.toStringAsFixed(6);
      _storeCategory = place.inferredCategory;
      _selectedPlaceId = place.placeId;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Loaded "${place.name}" into the form. Review radius and tap Save Store.',
        ),
      ),
    );
  }

  Future<void> _handleSaveStore() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final store = SavedStore(
      id: _existingStore?.id ?? '',
      userId: user.uid,
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      category: _storeCategory,
      latitude: double.parse(_latController.text.trim()),
      longitude: double.parse(_lngController.text.trim()),
      radiusMeters: _radiusMeters,
      placeId: _selectedPlaceId,
      isActive: _existingStore?.isActive ?? true,
      createdAt: _existingStore?.createdAt ?? DateTime.now(),
    );

    await ref.read(storeControllerProvider.notifier).saveStore(store);
    if (!mounted) return;

    final result = ref.read(storeControllerProvider);
    if (result.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save store: ${result.error}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? '"${store.name}" updated.'
              : '"${store.name}" saved (${store.radiusMeters.round()}m radius).',
        ),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final stores = ref.watch(savedStoresProvider).value ?? const <SavedStore>[];
    final prefs =
        ref.watch(userPreferencesProvider).value ?? const UserPreferences();
    _populateIfNeeded(stores, prefs);

    final isSaving = ref.watch(storeControllerProvider).isLoading;
    final apiConfig = ref.watch(apiConfigProvider).value;
    final pos = ref.watch(currentPositionProvider).value;
    final isDetectingGps = ref.watch(currentPositionProvider).isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Saved Store' : 'Add & Discover Stores'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          if (!_isEditing) ...[
            if (!(apiConfig?.isPlacesConfigured ?? false)) ...[
              const PhaseNoticeBanner(
                title: 'Google Places Key Optional',
                description:
                    'Add MAPS_API_KEY (with Places API New enabled) to android/local.properties for store search, or use "Use Current GPS" below.',
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _runPlacesSearch(nearby: false),
              decoration: InputDecoration(
                labelText: 'Search Nearby Stores (Google Places)',
                hintText: 'e.g., supermarket, pharmacy',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Search Places',
                  onPressed: _isSearchingPlaces
                      ? null
                      : () => _runPlacesSearch(nearby: false),
                  icon: const Icon(Icons.travel_explore),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _isSearchingPlaces
                    ? null
                    : () => _runPlacesSearch(nearby: true),
                icon: _isSearchingPlaces
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.near_me_outlined, size: 18),
                label: const Text('Find Nearby Stores'),
              ),
            ),
            if (_placesError != null) ...[
              const SizedBox(height: 10),
              Text(
                _placesError!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
            if (_placeResults.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < _placeResults.length; i++) ...[
                      Builder(
                        builder: (context) {
                          final place = _placeResults[i];
                          final dist = pos == null
                              ? null
                              : GeoDistance.metersBetween(
                                  startLat: pos.latitude,
                                  startLng: pos.longitude,
                                  endLat: place.latitude,
                                  endLng: place.longitude,
                                );
                          return ListTile(
                            leading: Icon(place.inferredCategory.icon),
                            title: Text(place.name),
                            subtitle: Text(
                              dist == null
                                  ? place.address
                                  : '${GeoDistance.formatMeters(dist)} • ${place.address}',
                            ),
                            trailing: TextButton(
                              onPressed: () => _applyPlaceToForm(place),
                              child: const Text('Select'),
                            ),
                            onTap: () => _applyPlaceToForm(place),
                          );
                        },
                      ),
                      if (i < _placeResults.length - 1)
                        const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isEditing ? 'Update Store Details' : 'Store Details',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              TextButton.icon(
                onPressed: isSaving || isDetectingGps
                    ? null
                    : _fillFromCurrentGps,
                icon: isDetectingGps
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_outlined, size: 18),
                label: const Text('Use Current GPS'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  enabled: !isSaving,
                  textCapitalization: TextCapitalization.words,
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
                  enabled: !isSaving,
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
                  onChanged: isSaving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _storeCategory = value);
                          }
                        },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _latController,
                        enabled: !isSaving,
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
                        enabled: !isSaving,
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
                  onChanged: isSaving
                      ? null
                      : (value) => setState(() => _radiusMeters = value),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: isSaving ? null : _handleSaveStore,
                  icon: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isEditing ? 'Update Store' : 'Save Store'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
