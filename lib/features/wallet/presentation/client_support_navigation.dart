import 'package:flutter/material.dart';
import 'client_support_tickets_screen.dart';

void openClientSupportTickets(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const ClientSupportTicketsScreen(),
    ),
  );
}
