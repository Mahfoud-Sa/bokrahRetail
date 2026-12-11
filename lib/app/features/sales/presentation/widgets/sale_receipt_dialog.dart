import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/sale_document_mapper.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/printable_document_dialog.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:flutter/material.dart';

class SaleReceiptDialog extends StatelessWidget {
  final SaleEntity sale;
  final StoreEntity? store;
  final bool showNewSaleAction;

  const SaleReceiptDialog({
    super.key,
    required this.sale,
    this.store,
    this.showNewSaleAction = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final document = SaleDocumentMapper.fromSale(sale, store: store);

    return PrintableDocumentDialog(
      document: document,
      storeId: DocumentLayoutHelper.resolveStoreId(store),
      dialogTitle: l10n.posReceiptTitle,
      titleIcon: Icons.receipt_long_outlined,
      primaryCloseLabel: showNewSaleAction
          ? l10n.posReceiptNewSale
          : l10n.close,
    );
  }
}
