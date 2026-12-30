import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/language_service.dart';
import '../../services/location_service.dart';
import '../../models/pharmacy_model.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import 'package:intl/intl.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AuthService authService;
  final DatabaseService dbService;

  const AdminDashboardScreen({
    super.key,
    required this.authService,
    required this.dbService,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _requireEmailOtp = true;
  int _freshnessHours = 48;

  void _showReviewDialog(Pharmacy pharmacy) {
    PharmacyStatus selectedStatus = pharmacy.status;
    final notesController = TextEditingController(text: pharmacy.adminReviewNotes ?? '');

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Review: ${pharmacy.name}', style: const TextStyle(fontSize: 16)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('License: ${pharmacy.licenseNumber}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Location: ${pharmacy.address} (${pharmacy.area})'),
                    Text('Contact: ${pharmacy.phone} • ${pharmacy.email}'),
                    const SizedBox(height: 12),
                    const Text('Administrative Decision:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<PharmacyStatus>(
                      value: selectedStatus,
                      decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                      items: PharmacyStatus.values.map((s) {
                        return DropdownMenuItem(value: s, child: Text(s.displayName));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedStatus = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Review Notes & Verification Audit *',
                        hintText: 'Verified license against regional registry...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Notice: Admin approval verifies platform data completeness and does not imply government medical endorsement.',
                      style: TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    widget.dbService.adminReviewPharmacy(
                      pharmacyId: pharmacy.id,
                      newStatus: selectedStatus,
                      reviewNotes: notesController.text.trim().isEmpty
                          ? 'Verification processed by Administrator.'
                          : notesController.text.trim(),
                      adminUser: widget.authService.currentUser,
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Pharmacy status updated to: ${selectedStatus.displayName}')),
                    );
                    setState(() {});
                  },
                  child: const Text('Submit Decision'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showReportResolutionDialog(InformationReport report) {
    ReportStatus selectedStatus = ReportStatus.resolved;
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Moderate Report', style: TextStyle(fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reason: ${report.reason}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Details: "${report.description}"', style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
              const SizedBox(height: 12),
              const Text('Resolution Action:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              DropdownButtonFormField<ReportStatus>(
                value: selectedStatus,
                decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                items: [ReportStatus.resolved, ReportStatus.dismissed].map((s) {
                  return DropdownMenuItem(value: s, child: Text(s.displayName));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() {
                      selectedStatus = val;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Resolution Action / Notes',
                  hintText: 'e.g. Contacted pharmacy rep to correct stock status.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                widget.dbService.resolveReport(
                  reportId: report.id,
                  status: selectedStatus,
                  resolutionNotes: notesController.text.trim().isEmpty
                      ? 'Action verified by administrator.'
                      : notesController.text.trim(),
                  adminUser: widget.authService.currentUser,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Report marked as: ${selectedStatus.displayName}')),
                );
                setState(() {});
              },
              child: const Text('Save Action'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    final isSuperAdmin = widget.authService.currentUser.isSuperAdmin;

    return DefaultTabController(
      key: ValueKey(isSuperAdmin),
      length: isSuperAdmin ? 4 : 3,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Expanded(
                child: Text(
                  isSuperAdmin ? lang.t('role_super_admin') : lang.t('admin_dashboard_title'),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              if (isSuperAdmin)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'SUPER',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                ),
            ],
          ),
          bottom: TabBar(
            isScrollable: isSuperAdmin,
            indicatorColor: const Color(0xFF0F766E),
            labelColor: const Color(0xFF0F766E),
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(icon: const Icon(Icons.store), text: lang.t('nav_pharmacies')),
              Tab(icon: const Icon(Icons.flag), text: lang.t('customer_reports')),
              Tab(icon: const Icon(Icons.history), text: lang.t('activity_logs')),
              if (isSuperAdmin)
                const Tab(icon: Icon(Icons.security), text: 'Platform Control'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Pharmacies Management & Approvals
            _buildPharmaciesTab(),
            // Tab 2: Information Reports Moderation Queue
            _buildReportsTab(),
            // Tab 3: System Audit Activity Logs
            _buildAuditLogsTab(),
            if (isSuperAdmin) _buildSuperAdminControlTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildPharmaciesTab() {
    final allPharmacies = widget.dbService.pharmacies;
    final verifiedCount =
        allPharmacies.where((p) => p.status == PharmacyStatus.approved).length;
    final pendingCount =
        allPharmacies.where((p) => p.status == PharmacyStatus.pending).length;
    final totalReservations = widget.dbService.reservations.length;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: allPharmacies.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF99F6E4)),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                Text(
                  'Pharmacies: ${allPharmacies.length} ($verifiedCount verified, $pendingCount pending)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
                Text(
                  'Medicines: ${widget.dbService.medicines.length} • Reservations: $totalReservations',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF0F766E)),
                ),
              ],
            ),
          );
        }
        final p = allPharmacies[index - 1];

        Color badgeColor;
        switch (p.status) {
          case PharmacyStatus.approved:
            badgeColor = const Color(0xFF15803D);
            break;
          case PharmacyStatus.pending:
            badgeColor = const Color(0xFFB45309);
            break;
          case PharmacyStatus.rejected:
          case PharmacyStatus.suspended:
            badgeColor = const Color(0xFFB91C1C);
            break;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        p.status.displayName,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('License: ${p.licenseNumber} • Area: ${p.area}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                Text('Address: ${p.address} • Phone: ${p.phone}',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                if (p.adminReviewNotes != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('Review Notes: ${p.adminReviewNotes}',
                        style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                  ),
                ],
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.rate_review, size: 14),
                      label: const Text('Review & Set Status', style: TextStyle(fontSize: 12)),
                      onPressed: () => _showReviewDialog(p),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReportsTab() {
    final reports = widget.dbService.reports;

    if (reports.isEmpty) {
      return const Center(child: Text('No reports submitted.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reports.length,
      itemBuilder: (context, index) {
        final r = reports[index];
        final pharm = widget.dbService.getPharmacy(r.pharmacyId);
        final med = r.medicineId != null ? widget.dbService.getMedicine(r.medicineId!) : null;

        final isPending = r.status == ReportStatus.pending;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: isPending ? Colors.orange.shade300 : Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      r.reason,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isPending ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        r.status.displayName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isPending ? const Color(0xFFB45309) : const Color(0xFF15803D),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Pharmacy: ${pharm?.name ?? "Unknown"}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                if (med != null)
                  Text('Medicine Involved: ${med.genericName} (${med.brandName})',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF0F766E))),
                const SizedBox(height: 4),
                Text('User Report: "${r.description}"',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade800)),
                if (r.adminResolutionNotes != null) ...[
                  const SizedBox(height: 6),
                  Text('Admin Action: ${r.adminResolutionNotes}',
                      style: const TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w600)),
                ],
                if (isPending) ...[
                  const Divider(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check, size: 14),
                      label: const Text('Take Action / Resolve', style: TextStyle(fontSize: 12)),
                      onPressed: () => _showReportResolutionDialog(r),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuditLogsTab() {
    final logs = widget.dbService.activityLogs;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          elevation: 0,
          color: Colors.grey.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            dense: true,
            leading: const CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFF0F766E),
              child: Icon(Icons.history, color: Colors.white, size: 16),
            ),
            title: Text(log.description, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${log.userDisplayName} • ${DateFormat("MMM dd, yyyy h:mm a").format(log.timestamp)}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(log.actionType, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSuperAdminControlTab() {
    final location = LocationService();
    final subCities = location.availableAreas.where((a) => a != 'All Areas').toList();
    final demoAccounts = [
      AuthService.superAdminUser,
      AuthService.adminUser,
      AuthService.pharmacyRepUser,
      AuthService.reviewerUser,
      AuthService.customerUser,
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Super Admin Platform Controls',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Require Email OTP Verification', style: TextStyle(fontSize: 14)),
                subtitle: const Text('Enforce 6-digit SMTP verification during registration'),
                value: _requireEmailOtp,
                activeColor: const Color(0xFF0F766E),
                onChanged: (val) => setState(() => _requireEmailOtp = val),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Listing Freshness Threshold', style: TextStyle(fontSize: 14)),
                subtitle: Text('Show warning on listings older than $_freshnessHours hours'),
                trailing: DropdownButton<int>(
                  value: _freshnessHours,
                  items: const [
                    DropdownMenuItem(value: 24, child: Text('24h')),
                    DropdownMenuItem(value: 48, child: Text('48h')),
                    DropdownMenuItem(value: 72, child: Text('72h')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _freshnessHours = v);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Managed Roles & Accounts (${demoAccounts.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...demoAccounts.map(
          (u) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              dense: true,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFCCFBF1),
                child: Icon(Icons.person_outline, color: Color(0xFF0F766E), size: 18),
              ),
              title: Text(u.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: Text('${u.email} • ${u.role.displayName}', style: const TextStyle(fontSize: 11.5)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Configured Addis Ababa Sub-Cities (${subCities.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: subCities
              .map(
                (city) => Chip(
                  label: Text(city, style: const TextStyle(fontSize: 12)),
                  backgroundColor: const Color(0xFFF0FDFA),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
