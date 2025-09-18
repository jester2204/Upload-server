enum UploadStatus { pending, uploading, success, error }

class UploadItem {
  UploadItem({
    required this.id,
    required this.path,
    this.bytes,
    this.status = UploadStatus.pending,
    this.progress = 0,
  });

  final String id; // local unique id
  final String path; // file path (picked)
  final List<int>? bytes; // optionally in-memory
  final UploadStatus status;
  final int progress; // 0..100

  UploadItem copyWith({
    UploadStatus? status,
    int? progress,
  }) {
    return UploadItem(
      id: id,
      path: path,
      bytes: bytes,
      status: status ?? this.status,
      progress: progress ?? this.progress,
    );
  }
}


