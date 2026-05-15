import 'package:flutter/material.dart';
import '../../domain/entities/card_details.dart';

/// Visual card representation showing masked number, expiry, and holder name.
class CardDisplayWidget extends StatelessWidget {
  const CardDisplayWidget({
    super.key,
    required this.cardDetails,
    this.showRawNumber = false,
  });

  final CardDetails cardDetails;
  final bool showRawNumber;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardVisual(
          cardDetails: cardDetails,
          showRawNumber: showRawNumber,
        ),
        const SizedBox(height: 20),
        _DetailsTable(cardDetails: cardDetails),
      ],
    );
  }
}

// ─── Credit-card shaped visual ───────────────────────────────────────────────

class _CardVisual extends StatelessWidget {
  const _CardVisual({
    required this.cardDetails,
    required this.showRawNumber,
  });

  final CardDetails cardDetails;
  final bool showRawNumber;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 85.6 / 54, // ISO/IEC 7810 ID-1 standard
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A237E), Color(0xFF283593)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A237E).withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Chip icon
                Container(
                  width: 40,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                // Card network label
                if (cardDetails.cardType != CardType.unknown)
                  Text(
                    cardDetails.cardType.iconAsset,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 1,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            // Card number
            Text(
              showRawNumber && cardDetails.cardNumber != null
                  ? cardDetails.formattedCardNumber
                  : cardDetails.maskedCardNumber,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                letterSpacing: 3,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CARD HOLDER',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 9,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cardDetails.cardHolderName ?? '─────────',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'EXPIRES',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 9,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cardDetails.expiryDate ?? '──/──',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Extracted data table ─────────────────────────────────────────────────────

class _DetailsTable extends StatelessWidget {
  const _DetailsTable({required this.cardDetails});

  final CardDetails cardDetails;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Extracted Data',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Divider(height: 20),
            _DataRow(
              label: 'Card Number',
              value: cardDetails.maskedCardNumber,
              icon: Icons.credit_card_rounded,
            ),
            _DataRow(
              label: 'Expiry Date',
              value: cardDetails.expiryDate ?? 'Not found',
              icon: Icons.calendar_month_rounded,
              valueColor: cardDetails.expiryDate == null ? Colors.grey : null,
            ),
            _DataRow(
              label: 'Card Holder',
              value: cardDetails.cardHolderName ?? 'Not found',
              icon: Icons.person_rounded,
              valueColor:
                  cardDetails.cardHolderName == null ? Colors.grey : null,
            ),
            _DataRow(
              label: 'Card Type',
              value: cardDetails.cardType.displayName,
              icon: Icons.payment_rounded,
            ),
            _DataRow(
              label: 'Luhn Valid',
              value: cardDetails.isValid ? 'Yes ✓' : 'No ✗',
              icon: Icons.verified_rounded,
              valueColor:
                  cardDetails.isValid ? Colors.green.shade700 : Colors.red,
            ),
          ],
        ),
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 10),
          Text(
            '$label:',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? Theme.of(context).colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}