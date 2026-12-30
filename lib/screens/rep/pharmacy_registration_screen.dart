import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/language_service.dart';
import '../../services/location_service.dart';
import '../../widgets/custom_dropdown.dart';

class PharmacyRegistrationScreen extends StatefulWidget {
  final AuthService authService;
  final DatabaseService dbService;
  final LocationService locationService;

  const PharmacyRegistrationScreen({
    super.key,
    required this.authService,
    required this.dbService,
    required this.locationService,
  });

  @override
  State<PharmacyRegistrationScreen> createState() => _PharmacyRegistrationScreenState();
}

class _PharmacyRegistrationScreenState extends State<PharmacyRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _licenseController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _hoursController = TextEditingController(text: 'Mon - Sat: 8:00 AM - 10:00 PM');

  late String _selectedArea;
  final List<String> _selectedServices = [];

  final List<String> _commonServices = [
    'Prescription Dispensing',
    'Blood Pressure Check',
    'Diabetes Screening',
    'Vaccination Support',
    'Compounding Medicine',
    'Wheelchair Accessible',
    'Open 24 Hours',
  ];

  @override
  void initState() {
    super.initState();
    _selectedArea = widget.locationService.availableAreas.firstWhere(
      (a) => a != 'All Areas',
      orElse: () => 'Addis Ketema',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _licenseController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  void _submitRegistration() {
    if (!_formKey.currentState!.validate()) return;

    final user = widget.authService.currentUser;

    final newPharm = widget.dbService.submitPharmacyRegistration(
      name: _nameController.text.trim(),
      licenseNumber: _licenseController.text.trim(),
      address: _addressController.text.trim(),
      area: _selectedArea,
      latitude: widget.locationService.deviceLatitude + 0.005,
      longitude: widget.locationService.deviceLongitude + 0.005,
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      openingHours: _hoursController.text.trim(),
      services: _selectedServices,
      submittingUser: user,
    );

    // If user is registered customer or visitor, we can also link or note
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Color(0xFF0F766E)),
            SizedBox(width: 8),
            Text('Registration Submitted'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your pharmacy registration for "${newPharm.name}" has been recorded with status: Pending Review.',
            ),
            const SizedBox(height: 10),
            const Text(
              'Per system business rules, the pharmacy will not appear in public searches until approved by a System Administrator.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx); // Close dialog
              Navigator.pop(context); // Close screen
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pharmacy Registration', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Notice banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.shield_outlined, color: Color(0xFF1D4ED8)),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pharmacy profiles undergo administrator verification prior to public directory inclusion.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Text('Business Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Pharmacy Name *',
                  hintText: 'e.g. Apex Community Pharmacy',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.store),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter pharmacy name' : null,
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _licenseController,
                decoration: const InputDecoration(
                  labelText: 'Pharmacy Operating License Number *',
                  hintText: 'e.g. PH-2024-9981',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter valid license number' : null,
              ),

              const SizedBox(height: 16),
              const Text('Location & Operating Hours', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              CustomDropdown<String>(
                value: _selectedArea,
                labelText: LanguageService().isAmharic
                    ? 'ክፍለ ከተማ / አካባቢ *'
                    : 'Sub-City / District Area *',
                leadingIcon: Icons.location_city_rounded,
                headerTitle: LanguageService().t('select_area'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                borderRadius: 8,
                borderColor: Colors.grey.shade500,
                options: widget.locationService.availableAreas
                    .where((a) => a != 'All Areas')
                    .map(
                      (area) => CustomDropdownOption<String>(
                        value: area,
                        label: widget.locationService.localizedArea(
                          area,
                          isAmharic: LanguageService().isAmharic,
                        ),
                        icon: Icons.location_on_outlined,
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedArea = val;
                  });
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Physical Street Address *',
                  hintText: 'e.g. 45 Commercial Street, Suite 101',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.home_work_outlined),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter street address' : null,
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _hoursController,
                decoration: const InputDecoration(
                  labelText: 'Operating Hours *',
                  hintText: 'e.g. Mon - Sun: 8:00 AM - 10:00 PM',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.access_time),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please specify operating hours' : null,
              ),

              const SizedBox(height: 16),
              const Text('Contact Information', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Public Contact Phone *',
                  hintText: 'e.g. +1 (555) 012-3456',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter contact phone' : null,
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Official Business Email *',
                  hintText: 'e.g. contact@apexpharmacy.com',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (val) => val == null || !val.contains('@') ? 'Please enter valid email' : null,
              ),

              const SizedBox(height: 16),
              const Text('Available Services & Facilities', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),

              ..._commonServices.map((service) {
                final isChecked = _selectedServices.contains(service);
                return CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(service, style: const TextStyle(fontSize: 13)),
                  value: isChecked,
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        _selectedServices.add(service);
                      } else {
                        _selectedServices.remove(service);
                      }
                    });
                  },
                );
              }),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.send),
                  label: const Text('Submit Application for Verification', style: TextStyle(fontSize: 15)),
                  onPressed: _submitRegistration,
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
