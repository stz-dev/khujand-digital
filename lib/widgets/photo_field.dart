import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import 'shell.dart';

/// Выбор одной картинки из галереи; уменьшается ещё до загрузки.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    required this.onPicked,
    this.bytes,
    this.current,
    this.onRemove,
  });

  /// Убрать выбранное или уже загруженное фото.
  final VoidCallback? onRemove;

  final ValueChanged<Uint8List> onPicked;
  final Uint8List? bytes;

  /// Уже загруженное фото при редактировании.
  final String? current;

  Future<void> _pick(BuildContext context) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 80,
      );
      if (file == null) return;
      final data = await file.readAsBytes();
      if (data.length > 3 * 1024 * 1024) {
        if (context.mounted) showMessage(context, S.photoFailed);
        return;
      }
      onPicked(data);
    } catch (_) {
      if (context.mounted) showMessage(context, S.photoFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget? preview = bytes != null
        ? Image.memory(bytes!, height: 180, fit: BoxFit.cover)
        : current != null
        ? Image.network(
            current!,
            height: 180,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (preview != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.s),
            child: preview,
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pick(context),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(preview == null ? S.addPhoto : S.changePhoto),
            ),
            if (preview != null && onRemove != null)
              TextButton.icon(
                onPressed: onRemove,
                icon: const Icon(Icons.close),
                label: Text(S.removePhoto),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(S.photoNote, style: context.caption),
        const SizedBox(height: 16),
      ],
    );
  }
}
