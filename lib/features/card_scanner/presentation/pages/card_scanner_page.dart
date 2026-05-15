import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/constants.dart';
import '../../../../shared/widgets/custom_error_widget.dart';
import '../../../../shared/widgets/image_preview_widget.dart';
import '../../../../shared/widgets/loading_overlay.dart';
import '../../../../shared/widgets/scan_options_bottom_sheet.dart';
import '../bloc/card_scanner_bloc.dart';
import '../bloc/card_scanner_event.dart';
import '../bloc/card_scanner_state.dart';
import '../widgets/card_display_widget.dart';

class CardScannerPage extends StatelessWidget {
  const CardScannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.cardScannerTitle),
        actions: [
          BlocBuilder<CardScannerBloc, CardScannerState>(
            builder: (context, state) {
              if (state is! CardScannerInitial) {
                return IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: 'Scan Again',
                  onPressed: () =>
                      context.read<CardScannerBloc>().add(const ResetCardScanner()),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocBuilder<CardScannerBloc, CardScannerState>(
        builder: (context, state) {
          return Stack(
            children: [
              _buildBody(context, state),
              if (state is CardScannerLoading)
                const LoadingOverlay(message: 'Scanning card…'),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, CardScannerState state) {
    if (state is CardScannerInitial) {
      return _ScanPrompt(
        onScan: () => _showScanOptions(context),
      );
    }

    if (state is CardScannerLoading) {
      return const Center(child: SizedBox.shrink());
    }

    if (state is CardScannerError) {
      return AppErrorWidget(
        message: state.message,
        onRetry: () => _showScanOptions(context),
        retryLabel: AppConstants.rescan,
      );
    }

    if (state is CardScannerNoDataFound) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ImagePreviewWidget(imagePath: state.imagePath),
            const SizedBox(height: 20),
            AppErrorWidget(
              message: AppConstants.errorNoCardData,
              icon: Icons.search_off_rounded,
              onRetry: () => _showScanOptions(context),
              retryLabel: AppConstants.rescan,
            ),
          ],
        ),
      );
    }

    if (state is CardScannerSuccess) {
      return _ScanResult(state: state);
    }

    return const SizedBox.shrink();
  }

  Future<void> _showScanOptions(BuildContext context) async {
    final source = await showScanOptionsSheet(context);
    if (source == null || !context.mounted) return;

    if (source == ScanSource.camera) {
      context.read<CardScannerBloc>().add(const ScanCardFromCamera());
    } else {
      context.read<CardScannerBloc>().add(const ScanCardFromGallery());
    }
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _ScanPrompt extends StatelessWidget {
  const _ScanPrompt({required this.onScan});
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.credit_card_rounded,
                size: 60,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Scan Your Card',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              'Hold your card steady and ensure it is well-lit for the best results.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onScan,
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text('Scan Card'),
              ),
            ),
            const SizedBox(height: 16),
            _SecurityNote(),
          ],
        ),
      ),
    );
  }
}

class _SecurityNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: Colors.green, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'All processing is done on-device. No data is sent to any server.',
              style: TextStyle(
                color: Colors.green,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanResult extends StatefulWidget {
  const _ScanResult({required this.state});
  final CardScannerSuccess state;

  @override
  State<_ScanResult> createState() => _ScanResultState();
}

class _ScanResultState extends State<_ScanResult> {
  bool _showRawNumber = false;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ImagePreviewWidget(imagePath: widget.state.imagePath),
          const SizedBox(height: 20),
          CardDisplayWidget(
            cardDetails: widget.state.cardDetails,
            showRawNumber: _showRawNumber,
          ),
          const SizedBox(height: 12),
          if (widget.state.cardDetails.cardNumber != null)
            TextButton.icon(
              onPressed: () => setState(() => _showRawNumber = !_showRawNumber),
              icon: Icon(_showRawNumber
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded),
              label: Text(
                _showRawNumber ? 'Hide Card Number' : 'Show Full Card Number',
              ),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}