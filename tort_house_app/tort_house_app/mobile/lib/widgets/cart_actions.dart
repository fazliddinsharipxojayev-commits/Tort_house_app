import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_providers.dart';
import 'app_toast.dart';
import 'bottom_sheet_host.dart';
import 'effects.dart';

/// Karta bosilganda: rasm mahsulot sahifasiga kattalashib o‘tadi.
void openProduct(BuildContext context, BuildContext photo, String productId) {
  PhotoHero.arm(photo);
  context.push('/products/$productId');
}

/// [photo] berilsa, mahsulot rasmi savatga uchib tushadi va yozuv chiqmaydi.
void addProductToCart(
  BuildContext context,
  WidgetRef ref,
  String productId, {
  BuildContext? photo,
}) {
  if (ref.read(branchProvider) == null) {
    unawaited(showBranchPicker(context, ref, pendingProductId: productId));
    return;
  }

  final image = ref.read(allProductsProvider)[productId]?.imageKey;
  final flying =
      photo != null && image != null && CartFlight.launch(photo, image);
  HapticFeedback.lightImpact();
  ref.read(cartProvider.notifier).add(productId);
  if (!flying || MediaQuery.accessibleNavigationOf(context)) {
    AppToast.show(context, 'Savatga qo‘shildi');
  }
}

void changeProductQuantity(
  BuildContext context,
  WidgetRef ref,
  String productId,
  int change,
) {
  if (change > 0 && ref.read(branchProvider) == null) {
    unawaited(showBranchPicker(context, ref, pendingProductId: productId));
    return;
  }

  HapticFeedback.selectionClick();
  final cart = ref.read(cartProvider.notifier);
  if (change > 0) {
    cart.add(productId);
  } else {
    cart.remove(productId);
  }
}

void toggleFavourite(BuildContext context, WidgetRef ref, String productId) {
  final added = ref.read(favouritesProvider.notifier).toggle(productId);
  if (added) HapticFeedback.lightImpact();
  AppToast.show(
    context,
    added ? 'Tanlanganlarga qo‘shildi' : 'Tanlanganlardan olindi',
  );
}
