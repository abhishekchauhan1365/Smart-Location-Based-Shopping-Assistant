import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/providers/app_bootstrap_provider.dart';
import 'package:smart_shopping_assistant/core/router/app_routes.dart';
import 'package:smart_shopping_assistant/core/utils/validators.dart';
import 'package:smart_shopping_assistant/core/widgets/status_badge.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';

/// Screen 14: Authenticated profile, name edit, settings links, sign out, and secure account deletion.
class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key});

  Future<void> _showEditNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final nameController = TextEditingController(text: currentName);
    final formKey = GlobalKey<FormState>();

    final updatedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Update Display Name'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  AppValidators.requiredText(v, fieldName: 'Display name'),
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                Navigator.of(dialogContext).pop(nameController.text.trim());
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    if (updatedName == null || !context.mounted) return;

    await ref
        .read(authControllerProvider.notifier)
        .updateDisplayName(updatedName);
    if (!context.mounted) return;
    final res = ref.read(authControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.hasError ? res.error.toString() : 'Display name updated.',
        ),
        backgroundColor: res.hasError
            ? Theme.of(context).colorScheme.error
            : null,
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text(
            'Sign out of your account on this device? Your cloud shopping lists stay safely stored.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Account Permanently'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This permanently removes your account, shopping items, saved stores, and history. '
                  'Enter your password to confirm.',
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  validator: AppValidators.password,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                Navigator.of(dialogContext).pop(passwordController.text);
              },
              child: const Text('Delete Account'),
            ),
          ],
        );
      },
    );

    passwordController.dispose();
    if (password == null || !context.mounted) return;

    await ref.read(authControllerProvider.notifier).deleteAccount(password);
    if (!context.mounted) return;
    final res = ref.read(authControllerProvider);
    if (res.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.error.toString()),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = ref.watch(authStateProvider).value;
    final isBusy = ref.watch(authControllerProvider).isLoading;

    final displayName = user?.displayName ?? 'Shopper';
    final email = user?.email ?? '';
    final createdAt = user?.createdAt;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Account')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colors.primaryContainer,
                    child: Text(
                      displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : 'S',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                displayName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit Name',
                              onPressed: isBusy
                                  ? null
                                  : () => _showEditNameDialog(
                                      context,
                                      ref,
                                      displayName,
                                    ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                            ),
                          ],
                        ),
                        if (email.isNotEmpty)
                          Text(
                            email,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        if (createdAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Member since ${DateFormat.yMMMd().format(createdAt)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        const StatusBadge(
                          label: 'Firebase Sync Active',
                          icon: Icons.verified_user_outlined,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: const Text('Location Settings'),
                  subtitle: const Text(
                    'Permissions, GPS status, radius, drive-by filter',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.locationSettings),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notification Settings'),
                  subtitle: const Text(
                    'Reminder channels, cooldown window, alert log',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.notificationSettings),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.slideshow_outlined),
                  title: const Text('Replay Onboarding'),
                  subtitle: const Text('View welcome & privacy screens again'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await ref
                        .read(appBootstrapProvider.notifier)
                        .resetOnboarding();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: isBusy ? null : () => _confirmSignOut(context, ref),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: isBusy
                ? null
                : () => _confirmDeleteAccount(context, ref),
            style: TextButton.styleFrom(foregroundColor: colors.error),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete Account'),
          ),
        ],
      ),
    );
  }
}
