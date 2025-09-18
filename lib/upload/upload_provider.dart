import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import 'upload_models.dart';

final dioProvider = Provider<Dio>((ref) {
  // Android эмулятор обращается к хосту через 10.0.2.2
  final isAndroid = defaultTargetPlatform == TargetPlatform.android;
  final base = isAndroid ? 'http://10.0.2.2:8080' : 'http://localhost:8080';
  final dio = Dio(
    BaseOptions(
      baseUrl: base,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
    ),
  );
  return dio;
});

class UploadQueueState {
  const UploadQueueState({
    required this.items,
    required this.currentUploadingIndex,
  });

  final List<UploadItem> items;
  final int? currentUploadingIndex;

  UploadQueueState copyWith({
    List<UploadItem>? items,
    int? currentUploadingIndex,
  }) {
    return UploadQueueState(
      items: items ?? this.items,
      currentUploadingIndex: currentUploadingIndex,
    );
  }
}

final uploadQueueProvider =
    NotifierProvider<UploadQueueNotifier, UploadQueueState>(UploadQueueNotifier.new);

class UploadQueueNotifier extends Notifier<UploadQueueState> {
  @override
  UploadQueueState build() {
    return const UploadQueueState(items: [], currentUploadingIndex: null);
  }

  void setPickedFiles(List<String> filePaths) {
    final limited = filePaths.take(5).toList();
    final items = limited
        .map((path) => UploadItem(id: path, path: path))
        .toList();
    state = UploadQueueState(items: items, currentUploadingIndex: null);
  }

  Future<void> startUploadQueue() async {
    if (state.items.isEmpty) return;
    // upload sequentially
    for (int i = 0; i < state.items.length; i++) {
      final item = state.items[i];
      if (item.status == UploadStatus.success) continue; // skip already done
      state = state.copyWith(currentUploadingIndex: i);
      final updated = await _uploadSingle(item);
      final newItems = [...state.items];
      newItems[i] = updated;
      state = state.copyWith(items: newItems);
    }
    state = state.copyWith(currentUploadingIndex: null);
  }

  Future<void> retryFailed() async {
    final failedIndexes = <int>[];
    for (int i = 0; i < state.items.length; i++) {
      if (state.items[i].status == UploadStatus.error) failedIndexes.add(i);
    }
    for (final i in failedIndexes) {
      state = state.copyWith(currentUploadingIndex: i);
      final updated = await _uploadSingle(state.items[i]);
      final newItems = [...state.items];
      newItems[i] = updated;
      state = state.copyWith(items: newItems);
    }
    state = state.copyWith(currentUploadingIndex: null);
  }

  Future<UploadItem> _uploadSingle(UploadItem item) async {
    final dio = this.ref.read(dioProvider);
    UploadItem current = item.copyWith(status: UploadStatus.uploading, progress: 0);
    _updateItem(current);
    try {
      final file = File(item.path);
      final fileName = p.basename(file.path);
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: fileName,
        ),
      });
      await dio.post(
        '/api/photos',
        data: formData,
        onSendProgress: (sent, total) {
          final progress = total > 0 ? (sent * 100 ~/ total) : 0;
          current = current.copyWith(progress: progress);
          _updateItem(current);
        },
      );
      current = current.copyWith(status: UploadStatus.success, progress: 100);
      _updateItem(current);
    } catch (e) {
      current = current.copyWith(status: UploadStatus.error);
      _updateItem(current);
    }
    return current;
  }

  void _updateItem(UploadItem item) {
    final index = state.items.indexWhere((x) => x.id == item.id);
    if (index == -1) return;
    final newItems = [...state.items];
    newItems[index] = item;
    state = state.copyWith(items: newItems);
  }
}


