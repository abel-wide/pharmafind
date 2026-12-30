import 'package:flutter/material.dart';
import '../../models/pharmacy_model.dart';
import '../../models/listing_model.dart';
import '../../models/medicine_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../widgets/availability_badge.dart';
import '../../widgets/freshness_indicator.dart';

class ManageListingsScreen extends StatefulWidget {
  final Pharmacy pharmacy;
  final AuthService authService;
  final DatabaseService dbService;

  const ManageListingsScreen({
    super.key,
    required this.pharmacy,
    required this.authService,
    required this.dbService,
  });

  @override
  State<ManageListingsScreen> createState() => _ManageListingsScreenState();
}

class _ManageListingsScreenState extends State<ManageListingsScreen> {
  void _openEditListingDialog(PharmacyListing listing, MedicineProduct medicine) {
    AvailabilityStatus selectedStatus = listing.status;
    final notesController = TextEditingController(text: listing.notes ?? '');
    final priceController = TextEditingController(
      text: listing.price != null ? listing.price!.toStringAsFixed(2) : '',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Update: ${medicine.genericName}', style: const TextStyle(fontSize: 16)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Formulation: ${medicine.brandName} (${medicine.strength}, ${medicine.dosageForm})',
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 14),
                    const Text('Reported Availability Status:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    ...AvailabilityStatus.values.map((status) {
                      return RadioListTile<AvailabilityStatus>(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(status.displayName, style: const TextStyle(fontSize: 13)),
                        subtitle: Text(status.accessibilitySymbol, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        value: status,
                        groupValue: selectedStatus,
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedStatus = val;
                            });
                          }
                        },
                      );
                    }),
                    const SizedBox(height: 10),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Estimated Retail Price (ETB)',
                        hintText: 'e.g. 14.50',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        labelText: 'Stock Note / Pack Size',
                        hintText: 'e.g. Pack of 30, Prescription needed',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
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
                    final double? parsedPrice = double.tryParse(priceController.text);
                    // Use database service to update (fulfilling FR-07, FR-10, FR-11)
                    final success = widget.dbService.updateListingAvailability(
                      listingId: listing.id,
                      newStatus: selectedStatus,
                      updatingUser: widget.authService.currentUser,
                      notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                      price: parsedPrice,
                    );

                    Navigator.pop(ctx);

                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Availability status updated successfully!'),
                          backgroundColor: Color(0xFF0F766E),
                        ),
                      );
                      setState(() {});
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Error: Unauthorized to update this pharmacy.'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Save Update'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openAddNewListingDialog() {
    final allMeds = widget.dbService.medicines;
    final existingListings = widget.dbService.getListingsForPharmacy(widget.pharmacy.id);
    final existingMedIds = existingListings.map((l) => l.medicineId).toSet();
    final availableToAdd = allMeds.where((m) => !existingMedIds.contains(m.id)).toList();

    if (availableToAdd.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All catalogue medicines are already listed for this pharmacy.')),
      );
      return;
    }

    MedicineProduct selectedMed = availableToAdd.first;
    AvailabilityStatus selectedStatus = AvailabilityStatus.available;
    final notesController = TextEditingController();
    final priceController = TextEditingController();
    final qtyController = TextEditingController(text: '20');
    final batchController = TextEditingController(text: 'BN-2026');

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Catalogue Medicine', style: TextStyle(fontSize: 16)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Medicine Product (Approved Catalogue):',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<MedicineProduct>(
                      value: selectedMed,
                      isExpanded: true,
                      decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                      items: availableToAdd.map((m) {
                        return DropdownMenuItem(
                          value: m,
                          child: Text('${m.genericName} (${m.brandName})', overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedMed = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text('Initial Availability Status:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<AvailabilityStatus>(
                      value: selectedStatus,
                      decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                      items: AvailabilityStatus.values.map((s) {
                        return DropdownMenuItem(value: s, child: Text(s.displayName));
                      }).toList(),
                      onChanged: (s) {
                        if (s != null) {
                          setDialogState(() {
                            selectedStatus = s;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Estimated Price (ETB)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Quantity',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: batchController,
                            decoration: const InputDecoration(
                              labelText: 'Batch No.',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        labelText: 'Pack / Stock Notes',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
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
                    final double? parsedPrice = double.tryParse(priceController.text);
                    final int parsedQty = int.tryParse(qtyController.text) ?? 20;
                    final success = widget.dbService.createPharmacyListing(
                      pharmacyId: widget.pharmacy.id,
                      medicineId: selectedMed.id,
                      status: selectedStatus,
                      creatingUser: widget.authService.currentUser,
                      notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                      price: parsedPrice,
                      quantity: parsedQty,
                      batchNumber: batchController.text.trim().isEmpty ? null : batchController.text.trim(),
                      expiryDate: DateTime.now().add(const Duration(days: 365)),
                    );

                    Navigator.pop(ctx);
                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('New medicine listing published!')),
                      );
                      setState(() {});
                    }
                  },
                  child: const Text('Add Listing'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listings = widget.dbService.getListingsForPharmacy(widget.pharmacy.id);

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.pharmacy.name} Inventory', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Medicine Listing',
            onPressed: _openAddNewListingDialog,
          ),
        ],
      ),
      body: listings.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  const Text('No medicine listings found for this pharmacy.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add First Listing'),
                    onPressed: _openAddNewListingDialog,
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: listings.length,
              itemBuilder: (context, index) {
                final listing = listings[index];
                final med = widget.dbService.getMedicine(listing.medicineId);
                if (med == null) return const SizedBox.shrink();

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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    med.genericName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  Text(
                                    '${med.brandName} • ${med.strength} (${med.dosageForm})',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF0F766E), fontWeight: FontWeight.w600),
                                  ),
                                  Text('Manufacturer: ${med.manufacturer}',
                                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                ],
                              ),
                            ),
                            AvailabilityBadge(status: listing.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FreshnessIndicator(lastUpdated: listing.lastUpdated),
                        if (listing.notes != null) ...[
                          const SizedBox(height: 4),
                          Text('Note: ${listing.notes}', style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                        ],
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (listing.price != null)
                              Text(
                                'Price: ETB ${listing.price!.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F766E)),
                              )
                            else
                              const Text('No price set', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F766E),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              ),
                              icon: const Icon(Icons.edit, size: 14),
                              label: const Text('Update Status', style: TextStyle(fontSize: 12)),
                              onPressed: () => _openEditListingDialog(listing, med),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0F766E),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Medicine', style: TextStyle(color: Colors.white)),
        onPressed: _openAddNewListingDialog,
      ),
    );
  }
}
