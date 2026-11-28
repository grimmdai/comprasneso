import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'widgets/shipping_address_card.dart';
import 'widgets/add_shipping_address_bottom_sheet.dart';

class ShippingAddressesScreen extends StatefulWidget {
  const ShippingAddressesScreen({super.key});

  @override
  State<ShippingAddressesScreen> createState() => _ShippingAddressesScreenState();
}

class _ShippingAddressesScreenState extends State<ShippingAddressesScreen> {
  void _showAddModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: NesoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => const AddShippingAddressBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: NesoColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Direcciones de Envío',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Botón para añadir dirección
            InkWell(
              onTap: _showAddModal,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: NesoColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: NesoColors.primary.withOpacity(0.4), width: 1.2),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline_rounded, color: NesoColors.primary, size: 22),
                    SizedBox(width: 10),
                    Text(
                      'Añadir Oficina Zoom o Puerta a Puerta',
                      style: TextStyle(color: NesoColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Tus direcciones guardadas',
              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            // Lista Firestore
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: user != null
                    ? FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection('shipping_addresses')
                        .orderBy('createdAt', descending: true)
                        .snapshots()
                    : const Stream.empty(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: NesoColors.primary));
                  }

                  final docs = snapshot.hasData ? snapshot.data!.docs : [];

                  if (docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.location_off_outlined, color: NesoColors.textMuted.withOpacity(0.5), size: 48),
                          const SizedBox(height: 10),
                          const Text(
                            'No tienes direcciones registradas',
                            style: TextStyle(color: NesoColors.textMuted, fontSize: 13, fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data() as Map<String, dynamic>;
                      final docId = docs[index].id;
                      final type = data['type'] ?? 'Oficina Zoom';
                      final title = data['title'] ?? 'Dirección';
                      final recipientName = data['recipientName'] ?? '';
                      final recipientPhone = data['recipientPhone'] ?? '';
                      final state = data['state'] ?? '';
                      final city = data['city'] ?? '';
                      final agencyCode = data['agencyCode'];
                      final streetAddress = data['streetAddress'];
                      final reference = data['reference'];

                      String locationDetails = type == 'Oficina Zoom'
                          ? '$city, $state'
                          : '$streetAddress, $city, $state${reference != null && reference.isNotEmpty ? ' (Ref: $reference)' : ''}';

                      return ShippingAddressCard(
                        type: type,
                        title: title,
                        recipientName: recipientName,
                        recipientPhone: recipientPhone,
                        locationDetails: locationDetails,
                        agencyCode: agencyCode,
                        onDelete: () async {
                          if (user != null) {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .collection('shipping_addresses')
                                .doc(docId)
                                .delete();
                          }
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
