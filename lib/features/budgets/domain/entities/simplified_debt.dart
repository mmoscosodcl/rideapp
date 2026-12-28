import 'package:equatable/equatable.dart';

/// A single minimum-transaction transfer output by the bipartite greedy
/// debt simplification engine: [fromUid] owes [amount] to [toUid].
class SimplifiedDebt extends Equatable {
  const SimplifiedDebt({
    required this.fromUid,
    required this.toUid,
    required this.amount,
  });

  final String fromUid;
  final String toUid;
  final double amount;

  @override
  List<Object?> get props => [fromUid, toUid, amount];
}
