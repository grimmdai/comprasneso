import 'package:flutter/material.dart';

class NesoTourKeys {
  final GlobalKey profileHeader = GlobalKey(debugLabel: 'tour_profile_header');
  final GlobalKey contractsAndTxRow =
      GlobalKey(debugLabel: 'tour_contracts_and_tx_row');
  final GlobalKey gamingAccountsAction =
      GlobalKey(debugLabel: 'tour_gaming_accounts_action');
  final GlobalKey paymentMethodsAction =
      GlobalKey(debugLabel: 'tour_payment_methods_action');
  final GlobalKey shippingAddressesAction =
      GlobalKey(debugLabel: 'tour_shipping_addresses_action');
  final GlobalKey supportAction = GlobalKey(debugLabel: 'tour_support_action');

  final GlobalKey rechargesOverview =
      GlobalKey(debugLabel: 'tour_recharges_overview');

  final GlobalKey catalogOverview =
      GlobalKey(debugLabel: 'tour_catalog_overview');
  final GlobalKey firstCatalogCard =
      GlobalKey(debugLabel: 'tour_first_catalog_card');
}
