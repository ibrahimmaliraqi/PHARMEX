import 'package:flutter/widgets.dart';
import 'package:pharmex/l10n/app_localizations.dart';

extension LocalizationContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;
}

extension AppLocalizationsDomainX on AppLocalizations {
  String dosageFormName(String code) {
    switch (code) {
      case 'tablet':
        return dosageFormTablet;
      case 'capsule':
        return dosageFormCapsule;
      case 'syrup':
        return dosageFormSyrup;
      case 'suspension':
        return dosageFormSuspension;
      case 'solution':
        return dosageFormSolution;
      case 'spray':
        return dosageFormSpray;
      case 'cream':
        return dosageFormCream;
      case 'ointment':
        return dosageFormOintment;
      case 'drops':
        return dosageFormDrops;
      case 'injection':
        return dosageFormInjection;
      case 'other':
      default:
        return dosageFormOther;
    }
  }

  String movementTypeName(String code) {
    switch (code) {
      case 'receive':
        return movementTypeReceive;
      case 'sale':
        return movementTypeSale;
      case 'outgoing':
        return movementTypeOutgoing;
      case 'damaged':
        return movementTypeDamaged;
      case 'expired':
        return movementTypeExpired;
      case 'adjustment_in':
        return movementTypeAdjustmentIn;
      case 'adjustment_out':
        return movementTypeAdjustmentOut;
      default:
        return code;
    }
  }

  String paymentMethodName(String code) {
    switch (code) {
      case 'cash':
        return paymentMethodCash;
      case 'card':
        return paymentMethodCard;
      case 'transfer':
        return paymentMethodTransfer;
      default:
        return code;
    }
  }

  String paymentStatusName(String status) {
    switch (status) {
      case 'pending':
        return paymentStatusPending;
      case 'processing':
        return paymentStatusProcessing;
      case 'paid':
        return paymentStatusPaid;
      case 'failed':
        return paymentStatusFailed;
      case 'cancelled':
        return paymentStatusCancelled;
      case 'rejected':
        return paymentStatusRejected;
      case 'refunded':
        return paymentStatusRefunded;
      default:
        return status;
    }
  }
}
