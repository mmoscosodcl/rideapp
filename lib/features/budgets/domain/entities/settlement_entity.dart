import 'package:equatable/equatable.dart';

/// Domain entity representing an immutable append-only peer-to-peer payment
/// in `workspaces/{wsId}/settlements/{settlementId}`.
class SettlementEntity extends Equatable {
  const SettlementEntity({
    required this.id,
    required this.workspaceId,
    required this.payerUid,
    required this.payeeUid,
    required this.amount,
    required this.currency,
    this.note,
    required this.settledAt,
    required this.createdBy,
    this.createdAt,
    required this.updatedBy,
    this.updatedAt,
    this.isDeleted = false,
    this.version = 1,
  });

  final String id;
  final String workspaceId;

  /// UID of the debtor making the payment.
  final String payerUid;

  /// UID of the creditor receiving the payment.
  final String payeeUid;

  /// Amount settled in the workspace's base currency.
  final double amount;
  final String currency;
  final String? note;
  final DateTime settledAt;
  final String createdBy;
  final DateTime? createdAt;
  final String updatedBy;
  final DateTime? updatedAt;
  final bool isDeleted;
  final int version;

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        payerUid,
        payeeUid,
        amount,
        currency,
        note,
        settledAt,
        createdBy,
        createdAt,
        updatedBy,
        updatedAt,
        isDeleted,
        version,
      ];
}
