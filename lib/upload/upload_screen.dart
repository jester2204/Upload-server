import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'upload_models.dart';
import 'upload_provider.dart';

class UploadScreenView extends ConsumerWidget {
  const UploadScreenView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(uploadQueueProvider);
    final notifier = ref.read(uploadQueueProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Photo Uploader')),
      body: Column(
        children: [
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final picked = await picker.pickMultiImage();
                    if (picked.isEmpty) return;
                    final paths = picked.map((x) => x.path).take(5).toList();
                    notifier.setPickedFiles(paths);
                  },
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Pick up to 5'),
                ),
                ElevatedButton.icon(
                  onPressed: state.items.isEmpty
                      ? null
                      : () => notifier.startUploadQueue(),
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Start upload'),
                ),
                OutlinedButton.icon(
                  onPressed: state.items.any((e) => e.status == UploadStatus.error)
                      ? () => notifier.retryFailed()
                      : null,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry failed'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (state.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _progressText(state),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final item = state.items[index];
                return _UploadTile(item: item);
              },
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemCount: state.items.length,
            ),
          ),
        ],
      ),
    );
  }

  String _progressText(UploadQueueState state) {
    final idx = state.currentUploadingIndex;
    if (idx == null) return 'Ready';
    return 'Uploading photo ${idx + 1} of ${state.items.length}';
  }
}

class _UploadTile extends StatelessWidget {
  const _UploadTile({required this.item});
  final UploadItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _thumb(item.path),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_statusText(item.status)),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: item.progress / 100.0,
                backgroundColor: Colors.grey.shade300,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text('${item.progress}%'),
      ],
    );
  }

  Widget _thumb(String path) {
    final file = File(path);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(
        file,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
      ),
    );
  }

  String _statusText(UploadStatus s) {
    switch (s) {
      case UploadStatus.pending:
        return 'Pending';
      case UploadStatus.uploading:
        return 'Uploading';
      case UploadStatus.success:
        return 'Uploaded';
      case UploadStatus.error:
        return 'Error';
    }
  }
}


