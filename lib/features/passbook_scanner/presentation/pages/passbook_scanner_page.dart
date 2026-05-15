import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/constants.dart';
import '../../../../shared/widgets/custom_error_widget.dart';
import '../../../../shared/widgets/image_preview_widget.dart';
import '../../../../shared/widgets/loading_overlay.dart';
import '../../../../shared/widgets/scan_options_bottom_sheet.dart';
import '../bloc/passbook_scanner_bloc.dart';
import '../bloc/passbook_scanner_event.dart';
import '../bloc/passbook_scanner_state.dart';
import '../widgets/bank_details_widget.dart';

class PassbookScannerPage extends StatelessWidget {
  const PassbookScannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.passbookScannerTitle),
        actions: [
          BlocBuilder<PassbookScannerBloc, PassbookScannerState>(
            builder: (context, state) {
              if (state is! PassbookScannerInitial) {
                return IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: 'Scan Again',
                  onPressed: () => context
                      .read<PassbookScannerBloc>()
                      .add(const ResetPassbookScanner()),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocBuilder<PassbookScannerBloc, PassbookScannerState>(
        builder: (context, state) {
          return Stack(
            children: [
              _buildBody(context, state),
              if (state is PassbookScannerLoading)
                const LoadingOverlay(message: 'Reading document…'),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, PassbookScannerState state) {
    if (state is PassbookScannerInitial) {
      return _ScanPrompt(onScan: () => _showScanOptions(context));
    }

    if (state is PassbookScannerLoading) {
      return const Center(child: SizedBox.shrink());
    }

    if (state is PassbookScannerError) {
      return AppErrorWidget(
        message: state.message,
        onRetry: () => _showScanOptions(context),
        retryLabel: AppConstants.rescan,
      );
    }

    if (state is PassbookScannerNoDataFound) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ImagePreviewWidget(imagePath: state.imagePath),
            const SizedBox(height: 20),
            AppErrorWidget(
              message: AppConstants.errorNoBankData,
              icon: Icons.search_off_rounded,
              onRetry: () => _showScanOptions(context),
              retryLabel: AppConstants.rescan,
            ),
          ],
        ),
      );
    }

    if (state is PassbookScannerSuccess) {
      return _ScanResult(state: state);
    }

    return const SizedBox.shrink();
  }

  Future<void> _showScanOptions(BuildContext context) async {
    final source = await showScanOptionsSheet(context);
    if (source == null || !context.mounted) return;

    if (source == ScanSource.camera) {
      context
          .read<PassbookScannerBloc>()
          .add(const ScanPassbookFromCamera());
    } else {
      context
          .read<PassbookScannerBloc>()
          .add(const ScanPassbookFromGallery());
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
                color: const Color(0xFF00695C).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_rounded,
                size: 60,
                color: Color(0xFF00695C),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Scan Your Passbook',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Take a photo or upload an image of your passbook or bank statement. Ensure the account details are clearly visible.',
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
                icon: const Icon(Icons.document_scanner_rounded),
                label: const Text('Scan Document'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00695C),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanResult extends StatefulWidget {
  const _ScanResult({required this.state});
  final PassbookScannerSuccess state;

  @override
  State<_ScanResult> createState() => _ScanResultState();
}

class _ScanResultState extends State<_ScanResult> {
  bool _showRawAccount = false;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ImagePreviewWidget(imagePath: widget.state.imagePath),
          const SizedBox(height: 20),
          BankDetailsWidget(
            bankDetails: widget.state.bankDetails,
            showRawAccountNumber: _showRawAccount,
          ),
          const SizedBox(height: 12),
          if (widget.state.bankDetails.accountNumber != null)
            TextButton.icon(
              onPressed: () =>
                  setState(() => _showRawAccount = !_showRawAccount),
              icon: Icon(_showRawAccount
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded),
              label: Text(_showRawAccount
                  ? 'Hide Account Number'
                  : 'Show Full Account Number'),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}