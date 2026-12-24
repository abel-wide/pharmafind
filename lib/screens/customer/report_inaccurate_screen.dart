import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/pharmacy_model.dart';
import '../../models/medicine_model.dart';

class ReportInaccurateScreen extends StatefulWidget {
  final AuthService authService;
  final DatabaseService dbService;
  final String? preselectedPharmacyId;
  final String? preselectedMedicineId;

  const ReportInaccurateScreen({
    super.key,
    required this.authService,
    required this.dbService,
    this.preselectedPharmacyId,
    this.preselectedMedicineId,
  });

  @override
  State<ReportInaccurateScreen> createState() => _ReportInaccurateScreenState();
}

class _ReportInaccurateScreenState extends State<ReportInaccurateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descController = TextEditingController();

  late Pharmacy _selectedPharmacy;
  MedicineProduct? _selectedMedicine;
  String _selectedReason = 'Reported Available but out of stock in store';

  final List<String> _reportReasons = [
    'Reported Available but out of stock in store',
    'Incorrect contact phone number or unreachable',
    'Incorrect operating hours listed',
    'Pharmacy permanently closed or relocated',
    'Incorrect medicine strength or dosage form listed',
    'Other inaccurate listing information',
  ];

  @override
  void initState() {
    super.initState();
    final activePharmacies = widget.dbService.getActivePharmacies();
    if (widget.preselectedPharmacyId != null) {
      _selectedPharmacy = widget.dbService.getPharmacy(widget.preselectedPharmacyId!) ??
          activePharmacies.first;
    } else {
      _selectedPharmacy = activePharmacies.first;
    }

    if (widget.preselectedMedicineId != null) {
      _selectedMedicine = widget.dbService.getMedicine(widget.preselectedMedicineId!);
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  void _submitReport() {
    if (!_formKey.currentState!.validate()) return;

    widget.dbService.submitReport(
      pharmacyId: _selectedPharmacy.id,
      medicineId: _selectedMedicine?.id,
      reason: _selectedReason,
      description: _descController.text.trim(),
      reportingUser: widget.authService.currentUser,
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Color(0xFF0F766E)),
            SizedBox(width: 8),
            Text('Report Submitted'),
          ],
        ),
        content: const Text(
          'Thank you for keeping PharmaFind accurate! Your report has been dispatched to the platform administrator for review and resolution.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activePharmacies = widget.dbService.getActivePharmacies();
    final allMedicines = widget.dbService.medicines;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Inaccuracy', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.flag_outlined, color: Color(0xFFD97706)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Community reports assist administrators in identifying outdated listings and sanctioning non-compliant profiles.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Text('Report Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              DropdownButtonFormField<Pharmacy>(
                value: _selectedPharmacy,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Select Pharmacy *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.store),
                ),
                items: activePharmacies.map((p) {
                  return DropdownMenuItem(value: p, child: Text(p.name, overflow: TextOverflow.ellipsis));
                }).toList(),
                onChanged: (p) {
                  if (p != null) {
                    setState(() {
                      _selectedPharmacy = p;
                    });
                  }
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<MedicineProduct?>(
                value: _selectedMedicine,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Medicine Concerned (Optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.medication),
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('General pharmacy issue (No specific medicine)')),
                  ...allMedicines.map((m) {
                    return DropdownMenuItem(
                      value: m,
                      child: Text('${m.genericName} (${m.brandName})', overflow: TextOverflow.ellipsis),
                    );
                  }),
                ],
                onChanged: (m) {
                  setState(() {
                    _selectedMedicine = m;
                  });
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _selectedReason,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Primary Reason for Report *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.error_outline),
                ),
                items: _reportReasons.map((r) {
                  return DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis));
                }).toList(),
                onChanged: (r) {
                  if (r != null) {
                    setState(() {
                      _selectedReason = r;
                    });
                  }
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _descController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Provide Observation Details *',
                  hintText: 'Describe what happened when you visited or called the pharmacy...',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please describe the discrepancy' : null,
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB91C1C),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.flag),
                  label: const Text('Submit Report to Administrator', style: TextStyle(fontSize: 15)),
                  onPressed: _submitReport,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
