import 'package:flutter/material.dart';
import '../models/machine.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

/// Confirmation dialog for returning a lent machine.
///
/// On confirm, stamps the current time as `returnedAt`, marks the
/// rental record 'Completed', and flips the machine back to 'Available'.
class ReturnConfirmDialog extends StatefulWidget {
  final Machine machine;
  final FirestoreService firestoreService;

  const ReturnConfirmDialog({
    super.key,
    required this.machine,
    required this.firestoreService,
  });

  @override
  State<ReturnConfirmDialog> createState() => _ReturnConfirmDialogState();
}

class _ReturnConfirmDialogState extends State<ReturnConfirmDialog> {
  bool _isProcessing = false;

  Future<void> _confirmReturn() async {
    setState(() => _isProcessing = true);

    try {
      await widget.firestoreService.returnMachine(widget.machine.id);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                    '${widget.machine.machineNumber} marked as returned'),
              ],
            ),
            backgroundColor: AppTheme.availableGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.lentRed,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Icon ──
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.availableGreen.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_return_rounded,
              color: AppTheme.availableGreen,
              size: 36,
            ),
          ),
          const SizedBox(height: 20),

          // ── Title ──
          Text(
            'Mark as Returned?',
            style: Theme.of(context).dialogTheme.titleTextStyle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // ── Description ──
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
              children: [
                const TextSpan(text: 'Machine '),
                TextSpan(
                  text: widget.machine.machineNumber,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const TextSpan(
                    text:
                        ' will be marked as returned and made available for lending again.'),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Timestamp note ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.access_time_rounded,
                    size: 16, color: Colors.blue.shade600),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Return time will be recorded automatically.',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed:
                    _isProcessing ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _confirmReturn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.availableGreen,
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_rounded, size: 20),
                          SizedBox(width: 6),
                          Text('Confirm Return'),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
