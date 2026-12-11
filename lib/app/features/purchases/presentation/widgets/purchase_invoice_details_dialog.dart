import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/document_layout_helper.dart';
import 'package:bokrah_retailer/app/features/document_designer/domain/services/purchase_document_mapper.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/widgets/printable_document_dialog.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PurchaseInvoiceDetailsDialog extends StatelessWidget {
  final PurchaseInvoiceEntity invoice;
  final StoreEntity? store;

  const PurchaseInvoiceDetailsDialog({
    super.key,
    required this.invoice,
    this.store,
  });

  StoreEntity? _resolveStore(BuildContext context) {
    if (store != null) return store;
    try {
      final state = context.read<StoreCubit>().state;
      if (state is StoreLoaded) return state.store;
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeStore = _resolveStore(context);
    final document = PurchaseDocumentMapper.fromPurchase(
      invoice,
      store: activeStore,
    );

    return PrintableDocumentDialog(
      document: document,
      storeId: DocumentLayoutHelper.resolveStoreId(activeStore),
      dialogTitle: l10n.purchaseDetailsTitle,
      titleIcon: Icons.inventory_outlined,
      primaryCloseLabel: l10n.close,
    );
  }
}
