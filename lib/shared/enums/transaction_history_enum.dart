enum TransactionHistoryEnum {
  pending,
  failed,
  completed;

  factory TransactionHistoryEnum.fromString(String? status) {
    switch (status?.toLowerCase()) {
      case 'rejected':
        return TransactionHistoryEnum.failed;
      case 'captured':
        return TransactionHistoryEnum.completed;
      default:
        return TransactionHistoryEnum.pending;
    }
  }
}


// extension on TransactionHistoryEnum{
 
// }