import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/rental_record.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

/// Chronological log of all rental transactions (newest first).
///
/// Shows machine number, customer details, timestamps, duration, and
/// search/status filters.
class RentalHistoryScreen extends StatefulWidget {
  const RentalHistoryScreen({super.key});

  @override
  State<RentalHistoryScreen> createState() => _RentalHistoryScreenState();
}

class _RentalHistoryScreenState extends State<RentalHistoryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final DateFormat _dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'All'; // 'All', 'Active', 'Completed'
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<RentalRecord> _filterRecords(List<RentalRecord> records) {
    return records.where((record) {
      final matchesStatus = _selectedFilter == 'All' ||
          (_selectedFilter == 'Active' && record.isActive) ||
          (_selectedFilter == 'Completed' && record.isCompleted);
      if (!matchesStatus) return false;

      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return record.customerName.toLowerCase().contains(q) ||
          record.mobileNumber.toLowerCase().contains(q) ||
          (record.machineNumber ?? '').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rental History'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.appBarGradient),
        ),
      ),
      body: StreamBuilder<List<RentalRecord>>(
        stream: _firestoreService.getAllRentalsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline_rounded,
                      size: 48, color: AppTheme.lentRed),
                  const SizedBox(height: 12),
                  Text(
                    'Error loading history',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            );
          }

          final records = snapshot.data ?? [];

          if (records.isEmpty) {
            return _buildEmptyState(context);
          }

          final activeCount = records.where((r) => r.isActive).length;
          final completedCount = records.length - activeCount;
          final filteredRecords = _filterRecords(records);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value.trim()),
                      decoration: InputDecoration(
                        hintText: 'Search customer, mobile, or machine...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _filterChip('All (${records.length})', 'All', primary),
                        const SizedBox(width: 8),
                        _filterChip('In Use ($activeCount)', 'Active', primary),
                        const SizedBox(width: 8),
                        _filterChip(
                            'Completed ($completedCount)', 'Completed', primary),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filteredRecords.isEmpty
                    ? Center(
                        child: Text(
                          'No matching rental records.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.grey.shade600),
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                        itemCount: filteredRecords.length,
                        itemBuilder: (context, index) {
                          return _RentalHistoryCard(
                            record: filteredRecords[index],
                            dateFormat: _dateFormat,
                            index: index,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(String label, String value, Color primary) {
    final selected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: primary.withValues(alpha: 0.14),
      side: BorderSide(color: selected ? primary : Colors.grey.shade300),
      labelStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? primary : Colors.grey.shade700,
      ),
      onSelected: (_) => setState(() => _selectedFilter = value),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.history_rounded,
                size: 64,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Rental History',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.grey.shade700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Rental records will appear here once\nyou start lending out machines.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade500,
                    height: 1.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// RENTAL HISTORY CARD
// ═══════════════════════════════════════════════════════════════════

class _RentalHistoryCard extends StatelessWidget {
  final RentalRecord record;
  final DateFormat dateFormat;
  final int index;

  const _RentalHistoryCard({
    required this.record,
    required this.dateFormat,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 50).clamp(0, 300)),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: AppTheme.cardShadow,
          border: Border.all(
            color: record.isActive
                ? AppTheme.inUseBadge.withValues(alpha: 0.2)
                : Colors.grey.shade100,
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header: Machine number + status badge ──
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: record.isActive
                          ? AppTheme.inUseBadge.withValues(alpha: 0.1)
                          : AppTheme.completedBadge.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(
                      Icons.agriculture_rounded,
                      size: 20,
                      color: record.isActive
                          ? AppTheme.inUseBadge
                          : AppTheme.completedBadge,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      record.machineNumber ?? 'Machine',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  AppTheme.statusBadge(
                    label: record.isActive ? 'In Use' : 'Completed',
                    color: record.isActive
                        ? AppTheme.inUseBadge
                        : AppTheme.completedBadge,
                    icon: record.isActive
                        ? Icons.timelapse_rounded
                        : Icons.check_circle_rounded,
                  ),
                ],
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),

              // ── Customer details ──
              _detailRow(
                Icons.person_rounded,
                'Customer',
                record.customerName,
              ),
              const SizedBox(height: 8),
              _detailRow(
                Icons.phone_rounded,
                'Mobile',
                record.mobileNumber,
              ),

              const SizedBox(height: 12),

              // ── Timestamps & Duration ──
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Column(
                  children: [
                    _timestampRow(
                      icon: Icons.output_rounded,
                      label: 'Rented Out',
                      time: dateFormat.format(record.rentedAt),
                      color: AppTheme.lentRed,
                    ),
                    if (record.returnedAt != null) ...[
                      const SizedBox(height: 8),
                      _timestampRow(
                        icon: Icons.assignment_return_rounded,
                        label: 'Returned',
                        time: dateFormat.format(record.returnedAt!),
                        color: AppTheme.completedBadge,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.timer_rounded,
                          size: 16,
                          color: record.isActive
                              ? AppTheme.inUseBadge
                              : Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Duration: ${_formatDuration(record.duration)}',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: record.isActive
                                ? AppTheme.inUseBadge
                                : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade400),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _timestampRow({
    required IconData icon,
    required String label,
    required String time,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade500,
          ),
        ),
        Expanded(
          child: Text(
            time,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.isNegative) return '0m';
    if (duration.inDays > 0) {
      return '${duration.inDays}d ${duration.inHours.remainder(24)}h';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';
    } else {
      return '${duration.inMinutes}m';
    }
  }
}
