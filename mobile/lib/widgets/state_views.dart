import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

class LoadingStateView extends StatelessWidget {
  const LoadingStateView({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: LedgerColors.ink,
            ),
          ),
          SizedBox(height: 16),
          Text(
            'Loading employees...',
            style: TextStyle(
              fontFamily: LedgerFonts.body,
              fontSize: 14,
              color: LedgerColors.secondaryInk,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.onRetry,
    required this.onAddEmployee,
  });

  final VoidCallback onRetry;
  final VoidCallback onAddEmployee;

  @override
  Widget build(BuildContext context) {
    return _StateCard(
      icon: Icons.people_outline_rounded,
      title: 'No employees yet',
      message: 'Add your first employee to start tracking service milestones.',
      actions: [
        ElevatedButton.icon(
          onPressed: onAddEmployee,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Employee'),
          style: ElevatedButton.styleFrom(
            backgroundColor: LedgerColors.ink,
            foregroundColor: LedgerColors.background,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        OutlinedButton(
          key: const Key('retry_button'),
          onPressed: onRetry,
          style: OutlinedButton.styleFrom(
            foregroundColor: LedgerColors.ink,
            side: const BorderSide(color: LedgerColors.cardBorder),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Retry'),
        ),
      ],
    );
  }
}

class FilteredEmptyStateView extends StatelessWidget {
  const FilteredEmptyStateView({super.key, required this.onClearFilters});

  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return _StateCard(
      icon: Icons.filter_list_off_rounded,
      title: 'No matching employees',
      message: 'Try a different name or clear the active filters.',
      actions: [
        OutlinedButton(
          key: const Key('clear_filters_button'),
          onPressed: onClearFilters,
          style: OutlinedButton.styleFrom(
            foregroundColor: LedgerColors.ink,
            side: const BorderSide(color: LedgerColors.ink),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Clear filters'),
        ),
      ],
    );
  }
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _StateCard(
      icon: Icons.cloud_off_rounded,
      title: 'Could not load the ledger',
      message: message,
      actions: [
        ElevatedButton.icon(
          key: const Key('retry_button'),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Retry'),
          style: ElevatedButton.styleFrom(
            backgroundColor: LedgerColors.ink,
            foregroundColor: LedgerColors.background,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      decoration: BoxDecoration(
        color: LedgerColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LedgerColors.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: LedgerColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 24, color: LedgerColors.secondaryInk),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: LedgerFonts.heading,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: LedgerColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: LedgerFonts.body,
                fontSize: 14,
                height: 1.45,
                color: LedgerColors.secondaryInk,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: actions,
          ),
        ],
      ),
    );
  }
}
