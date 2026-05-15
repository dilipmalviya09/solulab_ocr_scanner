import 'package:flutter/material.dart';
import '../../domain/entities/bank_details.dart';

/// Displays extracted bank details in a structured card layout.
class BankDetailsWidget extends StatelessWidget {
  const BankDetailsWidget({
    super.key,
    required this.bankDetails,
    this.showRawAccountNumber = false,
  });

  final BankDetails bankDetails;
  final bool showRawAccountNumber;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BankHeader(bankDetails: bankDetails),
        const SizedBox(height: 16),
        _DetailsCard(
          bankDetails: bankDetails,
          showRawAccountNumber: showRawAccountNumber,
        ),
      ],
    );
  }
}

// ─── Bank header banner ───────────────────────────────────────────────────────

class _BankHeader extends StatelessWidget {
  const _BankHeader({required this.bankDetails});
  final BankDetails bankDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00695C), Color(0xFF00897B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00695C).withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_rounded,
                  color: Colors.white70, size: 20),
              const SizedBox(width: 8),
              Text(
                bankDetails.bankName ?? 'Bank Account',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            bankDetails.accountHolderName ?? 'Account Holder',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            bankDetails.maskedAccountNumber,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
              letterSpacing: 3,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Details card ─────────────────────────────────────────────────────────────

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({
    required this.bankDetails,
    required this.showRawAccountNumber,
  });

  final BankDetails bankDetails;
  final bool showRawAccountNumber;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Extracted Details',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const Divider(height: 20),
            _DetailRow(
              icon: Icons.person_rounded,
              label: 'Account Holder',
              value: bankDetails.accountHolderName ?? 'Not found',
              missing: bankDetails.accountHolderName == null,
            ),
            _DetailRow(
              icon: Icons.numbers_rounded,
              label: 'Account Number',
              value: showRawAccountNumber
                  ? (bankDetails.accountNumber ?? 'Not found')
                  : bankDetails.maskedAccountNumber,
              missing: bankDetails.accountNumber == null,
            ),
            _DetailRow(
              icon: Icons.code_rounded,
              label: 'IFSC Code',
              value: bankDetails.ifscCode ?? 'Not found',
              missing: bankDetails.ifscCode == null,
            ),
            if (bankDetails.bankName != null)
              _DetailRow(
                icon: Icons.account_balance_rounded,
                label: 'Bank Name',
                value: bankDetails.bankName!,
                missing: false,
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.missing,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: missing
                  ? Colors.grey.shade100
                  : Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 18,
              color: missing
                  ? Colors.grey
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: missing
                        ? Colors.grey
                        : Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: missing ? FontWeight.normal : FontWeight.w600,
                    fontStyle: missing ? FontStyle.italic : FontStyle.normal,
                    fontFamily:
                        label == 'Account Number' || label == 'IFSC Code'
                            ? 'monospace'
                            : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}