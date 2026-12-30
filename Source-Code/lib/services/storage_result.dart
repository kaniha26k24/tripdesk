enum StorageStatus {
  success,
  partial,
  failure,
}

class StorageResult<T> {
  const StorageResult({
    required this.status,
    required this.message,
    this.data,
    this.corruptRawPreserved = false,
    this.migrationNeeded = false,
  });

  final StorageStatus status;
  final String message;
  final T? data;
  final bool corruptRawPreserved;
  final bool migrationNeeded;

  bool get isSuccess => status == StorageStatus.success;
  bool get isPartial => status == StorageStatus.partial;
  bool get isFailure => status == StorageStatus.failure;
}
