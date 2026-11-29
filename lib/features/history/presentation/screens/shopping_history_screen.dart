import 'package:material_ui/material_ui.dart';

import 'package:smart_shopping_assistant/core/widgets/empty_state_view.dart';
import 'package:smart_shopping_assistant/core/widgets/phase_notice_banner.dart';
import 'package:smart_shopping_assistant/core/widgets/section_header.dart';

/// Screen 11: Displays completed purchase history and rule-based recurring item suggestions.
class ShoppingHistoryScreen extends StatelessWidget {
  const ShoppingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shopping History')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: const [
          PhaseNoticeBanner(
            title: 'History & Rule-Based Suggestions (Phase 7)',
            description:
                'Purchasing items records timestamps, quantities, and stores. '
                'Once repeat intervals accumulate, rule-based suggestions will surface items due for restock.',
          ),
          SizedBox(height: 20),
          SectionHeader(title: 'Recurring Suggestions'),
          SizedBox(height: 10),
          EmptyStateView(
            icon: Icons.auto_awesome_outlined,
            title: 'No Recurring Patterns Yet',
            message:
                'Transparent rule-based predictions activate in Phase 7 once multiple purchase dates are recorded.',
          ),
          SizedBox(height: 20),
          SectionHeader(title: 'Completed Purchases'),
          SizedBox(height: 10),
          EmptyStateView(
            icon: Icons.history_toggle_off_outlined,
            title: 'Purchase History Is Empty',
            message:
                'Items marked as purchased in your shopping list will be archived here.',
          ),
        ],
      ),
    );
  }
}
