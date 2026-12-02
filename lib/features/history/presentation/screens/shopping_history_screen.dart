import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/utils/recurring_suggestion_engine.dart';
import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/section_header.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/history/application/history_providers.dart';

/// Screen 11: Displays completed purchase history and transparent rule-based restock suggestions.
class ShoppingHistoryScreen extends ConsumerStatefulWidget {
  const ShoppingHistoryScreen({super.key});

  @override
  ConsumerState<ShoppingHistoryScreen> createState() =>
      _ShoppingHistoryScreenState();
}

class _ShoppingHistoryScreenState
    extends ConsumerState<ShoppingHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleSuggestions(UserPreferences prefs, bool value) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    try {
      await ref
          .read(preferencesRepositoryProvider)
          .savePreferences(
            uid,
            prefs.copyWith(recurringSuggestionsEnabled: value),
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update suggestion setting: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _addSuggestion(RecurringSuggestion suggestion) async {
    await ref
        .read(historyControllerProvider.notifier)
        .addSuggestionToList(suggestion);
    if (!mounted) return;
    final state = ref.read(historyControllerProvider);
    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to add item: ${state.error}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added "${suggestion.itemName}" back to your list.'),
      ),
    );
  }

  Future<void> _reAddHistoryItem(ShoppingHistoryEntry entry) async {
    await ref
        .read(historyControllerProvider.notifier)
        .reAddFromHistory(entry);
    if (!mounted) return;
    final state = ref.read(historyControllerProvider);
    if (!state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added "${entry.itemName}" to your shopping list.'),
        ),
      );
    }
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear Shopping History'),
          content: const Text(
            'Delete all recorded purchase history entries? Active items on your list will stay untouched.',
          ),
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
              child: const Text('Clear All'),
            ),
          ],
        );
      },
    );
    if (confirmed == true && mounted) {
      await ref.read(historyControllerProvider.notifier).clearHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final prefs =
        ref.watch(userPreferencesProvider).value ?? const UserPreferences();
    final historyAsync = ref.watch(shoppingHistoryProvider);
    final suggestions = ref.watch(recurringSuggestionsProvider);
    final query = _searchController.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Shopping History')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            child: SwitchListTile(
              title: const Text('Rule-Based Restock Suggestions'),
              subtitle: const Text(
                'Analyze repeat purchase intervals (>= 2 buys, >= 1 day cadence) to highlight items due soon.',
              ),
              value: prefs.recurringSuggestionsEnabled,
              onChanged: (value) => _toggleSuggestions(prefs, value),
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Recurring Suggestions (${suggestions.length})',
          ),
          const SizedBox(height: 10),
          if (!prefs.recurringSuggestionsEnabled)
            const EmptyStateView(
              icon: Icons.auto_awesome_outlined,
              title: 'Suggestions Paused',
              message:
                  'Enable rule-based restock suggestions above to surface items approaching their normal purchase interval.',
            )
          else if (suggestions.isEmpty)
            const EmptyStateView(
              icon: Icons.auto_awesome_outlined,
              title: 'No Items Due for Restock',
              message:
                  'Purchase an item at least twice across separate days (not already on your list) to generate cadence-based suggestions.',
            )
          else
            for (final suggestion in suggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: suggestion.category.accentColor
                                  .withAlpha(32),
                              child: Icon(
                                suggestion.category.icon,
                                color: suggestion.category.accentColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    suggestion.itemName,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${suggestion.quantity} ${suggestion.unit} • ${suggestion.category.label}'
                                    '${suggestion.storeName != null ? ' • ${suggestion.storeName}' : ''}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(
                              label: suggestion.isOverdue ? 'Overdue' : 'Due Soon',
                              icon: suggestion.isOverdue
                                  ? Icons.schedule
                                  : Icons.autorenew,
                              backgroundColor: suggestion.isOverdue
                                  ? colors.tertiaryContainer
                                  : colors.primaryContainer,
                              foregroundColor: suggestion.isOverdue
                                  ? colors.onTertiaryContainer
                                  : colors.onPrimaryContainer,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          suggestion.explanation,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              suggestion.confidenceLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: () => _addSuggestion(suggestion),
                              icon: const Icon(
                                Icons.add_shopping_cart_outlined,
                                size: 18,
                              ),
                              label: const Text('Add to List'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 20),
          historyAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Text(
              'Failed to load purchase history: $err',
              style: TextStyle(color: colors.error),
            ),
            data: (entries) {
              final filtered = query.isEmpty
                  ? entries
                  : entries.where((e) {
                      final inName = e.itemName.toLowerCase().contains(query);
                      final inStore =
                          e.storeName?.toLowerCase().contains(query) ?? false;
                      final inCat =
                          e.category.label.toLowerCase().contains(query);
                      return inName || inStore || inCat;
                    }).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Completed Purchases (${entries.length})',
                    actionLabel: entries.isEmpty ? null : 'Clear All',
                    onAction: entries.isEmpty ? null : _confirmClearHistory,
                  ),
                  const SizedBox(height: 10),
                  if (entries.isNotEmpty) ...[
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Filter purchase history by item or store',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (entries.isEmpty)
                    const EmptyStateView(
                      icon: Icons.history_toggle_off_outlined,
                      title: 'Purchase History Is Empty',
                      message:
                          'Items marked as purchased in your shopping list will be archived here.',
                    )
                  else if (filtered.isEmpty)
                    const EmptyStateView(
                      icon: Icons.search_off_outlined,
                      title: 'No Matching Purchases',
                      message: 'Try clearing or adjusting your history search.',
                    )
                  else
                    for (final entry in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: ListTile(
                            leading: Icon(
                              entry.category.icon,
                              color: entry.category.accentColor,
                            ),
                            title: Text(
                              entry.itemName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              [
                                '${entry.quantity} ${entry.unit}',
                                entry.category.label,
                                if (entry.storeName != null &&
                                    entry.storeName!.isNotEmpty)
                                  entry.storeName!,
                                DateFormat.yMMMd().add_jm().format(
                                  entry.purchasedAt,
                                ),
                              ].join(' • '),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Buy Again',
                                  onPressed: () => _reAddHistoryItem(entry),
                                  icon: const Icon(
                                    Icons.add_shopping_cart_outlined,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete Entry',
                                  onPressed: () => ref
                                      .read(historyControllerProvider.notifier)
                                      .deleteEntry(entry),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: colors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
