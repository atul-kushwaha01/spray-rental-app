import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/machine.dart';
import '../models/rental_record.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/lend_out_dialog.dart';
import '../widgets/return_confirm_dialog.dart';

/// The main dashboard showing all machines and their current status.
///
/// Uses a single real-time Firestore stream so any changes (lend/return/add/delete)
/// are instantly reflected in the stats bar and machine list without duplicate listeners.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  final DateFormat _dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
  final TextEditingController _searchController = TextEditingController();

  late final AnimationController _fabController;
  String _selectedFilter = 'All'; // 'All', 'Available', 'Lent'
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _fabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Machine> _filterMachines(List<Machine> machines) {
    return machines.where((machine) {
      final matchesStatus = _selectedFilter == 'All' ||
          (_selectedFilter == 'Available' && machine.isAvailable) ||
          (_selectedFilter == 'Lent' && machine.isLent);
      if (!matchesStatus) return false;

      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return machine.machineNumber.toLowerCase().contains(q) ||
          machine.brandName.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Machine>>(
        stream: _firestoreService.getMachinesStream(),
        builder: (context, snapshot) {
          final machines = snapshot.data ?? [];
          final filteredMachines = _filterMachines(machines);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAppBar(context),
              _buildStatsBar(context, machines),
              if (machines.isNotEmpty) _buildSearchAndFilters(context, machines),
              _buildMachineList(context, snapshot, machines, filteredMachines),
            ],
          );
        },
      ),
      floatingActionButton: ScaleTransition(
        scale: CurvedAnimation(
          parent: _fabController,
          curve: Curves.elasticOut,
        ),
        child: FloatingActionButton.extended(
          heroTag: 'addMachine',
          onPressed: () => Navigator.pushNamed(context, '/add-machine'),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Machine'),
        ),
      ),
    );
  }

  // ─── App Bar with gradient ────────────────────────────────────
  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: const Text('Spray Machines'),
        background: Container(
          decoration: const BoxDecoration(gradient: AppTheme.appBarGradient),
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16, bottom: 20),
              child: Icon(
                Icons.agriculture_rounded,
                size: 80,
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.history_rounded),
          tooltip: 'Rental History',
          onPressed: () => Navigator.pushNamed(context, '/rental-history'),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ─── Stats bar (count of available/lent) ──────────────────────
  Widget _buildStatsBar(BuildContext context, List<Machine> machines) {
    final available = machines.where((m) => m.isAvailable).length;
    final lent = machines.where((m) => m.isLent).length;

    return SliverToBoxAdapter(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            _statChip(
              icon: Icons.inventory_2_rounded,
              label: 'Total',
              value: '${machines.length}',
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 12),
            _statChip(
              icon: Icons.check_circle_outline_rounded,
              label: 'Available',
              value: '$available',
              color: AppTheme.availableGreen,
            ),
            const SizedBox(width: 12),
            _statChip(
              icon: Icons.person_outline_rounded,
              label: 'Lent Out',
              value: '$lent',
              color: AppTheme.lentRed,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Search & Filter Chips ────────────────────────────────────
  Widget _buildSearchAndFilters(BuildContext context, List<Machine> machines) {
    final availableCount = machines.where((m) => m.isAvailable).length;
    final lentCount = machines.length - availableCount;
    final primary = Theme.of(context).colorScheme.primary;

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
              decoration: InputDecoration(
                hintText: 'Search by machine number or brand...',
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
                _filterChip('All (${machines.length})', 'All', primary),
                const SizedBox(width: 8),
                _filterChip('Available ($availableCount)', 'Available', primary),
                const SizedBox(width: 8),
                _filterChip('Lent ($lentCount)', 'Lent', primary),
              ],
            ),
          ],
        ),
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

  Widget _statChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color.withValues(alpha: 0.8),
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Machine list ─────────────────────────────────────────────
  Widget _buildMachineList(
    BuildContext context,
    AsyncSnapshot<List<Machine>> snapshot,
    List<Machine> allMachines,
    List<Machine> filteredMachines,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (snapshot.hasError) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 48, color: AppTheme.lentRed),
              const SizedBox(height: 12),
              Text(
                'Something went wrong',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                snapshot.error.toString(),
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (allMachines.isEmpty) {
      return SliverFillRemaining(
        child: _buildEmptyState(context),
      );
    }

    if (filteredMachines.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off_rounded,
                  size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(
                'No matching machines',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Try clearing your search or switching filters.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            return _MachineCard(
              machine: filteredMachines[index],
              firestoreService: _firestoreService,
              storageService: _storageService,
              dateFormat: _dateFormat,
            );
          },
          childCount: filteredMachines.length,
        ),
      ),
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
                color: AppTheme.availableGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.agriculture_rounded,
                size: 64,
                color: AppTheme.availableGreen.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Machines Yet',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.grey.shade700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the button below to add your\nfirst spray machine to the inventory.',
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
// MACHINE CARD WIDGET
// ═══════════════════════════════════════════════════════════════════

class _MachineCard extends StatelessWidget {
  final Machine machine;
  final FirestoreService firestoreService;
  final StorageService storageService;
  final DateFormat dateFormat;

  const _MachineCard({
    required this.machine,
    required this.firestoreService,
    required this.storageService,
    required this.dateFormat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        gradient: machine.isAvailable
            ? AppTheme.cardGradientAvailable
            : AppTheme.cardGradientLent,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: AppTheme.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image + Delete Menu ──
            _buildImageRow(context),
            // ── Details ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          machine.machineNumber,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          machine.brandName,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppTheme.statusBadge(
                    label: machine.isAvailable ? 'Available' : 'Lent Out',
                    color: machine.isAvailable
                        ? AppTheme.availableGreen
                        : AppTheme.lentRed,
                    icon: machine.isAvailable
                        ? Icons.check_circle_outline_rounded
                        : Icons.person_outline_rounded,
                  ),
                ],
              ),
            ),
            // ── Rental info (if lent) or Action button ──
            if (machine.isLent) _buildRentalInfo(context),
            _buildActionButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildImageRow(BuildContext context) {
    return Stack(
      children: [
        SizedBox(
          height: 160,
          width: double.infinity,
          child: machine.imageUrl.isNotEmpty
              ? Image.network(
                  machine.imageUrl,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      color: Colors.grey.shade100,
                      child: const Center(child: CircularProgressIndicator()),
                    );
                  },
                  errorBuilder: (context, error, stack) => _imagePlaceholder(),
                )
              : _imagePlaceholder(),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Material(
            color: Colors.black.withValues(alpha: 0.45),
            shape: const CircleBorder(),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded,
                  color: Colors.white, size: 20),
              onSelected: (value) {
                if (value == 'delete') {
                  _confirmDelete(context);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: machine.isLent ? Colors.grey : AppTheme.lentRed,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Delete Machine',
                        style: TextStyle(
                          color:
                              machine.isLent ? Colors.grey : AppTheme.lentRed,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: Colors.grey.shade100,
      child: Center(
        child: Icon(
          Icons.agriculture_rounded,
          size: 56,
          color: Colors.grey.shade300,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    if (machine.isLent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mark this machine as returned before deleting it.'),
          backgroundColor: AppTheme.lentRed,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Machine?'),
        content: Text(
          'Remove ${machine.machineNumber} (${machine.brandName}) from inventory? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.lentRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await firestoreService.deleteMachine(machine.id);
      if (machine.imageUrl.isNotEmpty) {
        await storageService.deleteMachineImage(machine.id);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${machine.machineNumber} deleted'),
            backgroundColor: AppTheme.availableGreen,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete machine: $e'),
            backgroundColor: AppTheme.lentRed,
          ),
        );
      }
    }
  }

  Widget _buildRentalInfo(BuildContext context) {
    return StreamBuilder<RentalRecord?>(
      stream: firestoreService.getActiveRentalStream(machine.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        final rental = snapshot.data;
        if (rental == null) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
              color: AppTheme.lentRed.withValues(alpha: 0.15),
            ),
          ),
          child: Column(
            children: [
              _infoRow(
                Icons.person_rounded,
                'Customer',
                rental.customerName,
              ),
              const SizedBox(height: 6),
              _infoRow(
                Icons.phone_rounded,
                'Mobile',
                rental.mobileNumber,
              ),
              const SizedBox(height: 6),
              _infoRow(
                Icons.access_time_rounded,
                'Rented',
                dateFormat.format(rental.rentedAt),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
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
            value,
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

  Widget _buildActionButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: SizedBox(
        width: double.infinity,
        child: machine.isAvailable
            ? ElevatedButton.icon(
                onPressed: () => _showLendOutDialog(context),
                icon: const Icon(Icons.output_rounded, size: 18),
                label: const Text('Lend Out'),
              )
            : OutlinedButton.icon(
                onPressed: () => _showReturnDialog(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.lentRed,
                  side: const BorderSide(
                    color: AppTheme.lentRed,
                    width: 1.5,
                  ),
                ),
                icon: const Icon(Icons.assignment_return_rounded, size: 18),
                label: const Text('Mark Returned'),
              ),
      ),
    );
  }

  void _showLendOutDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => LendOutDialog(
        machine: machine,
        firestoreService: firestoreService,
      ),
    );
  }

  void _showReturnDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => ReturnConfirmDialog(
        machine: machine,
        firestoreService: firestoreService,
      ),
    );
  }
}
