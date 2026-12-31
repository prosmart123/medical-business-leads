import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/visitor.dart';
import '../../data/ocr/card_reader.dart';
import '../providers/visitor_provider.dart';

class CardPhoto extends ConsumerWidget {
  const CardPhoto(this.card, {super.key});

  final VisitingCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = card.storagePath;
    if (path != null) {
      final provider = cardBytesProvider(path);
      return ref
          .watch(provider)
          .when(
            loading: () => const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading visiting card',
              ),
            ),
            error: (error, stack) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_cardLoadError(error), textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () => ref.invalidate(provider),
                    child: const Text('Retry visiting card'),
                  ),
                ],
              ),
            ),
            data: (bytes) => _display(MemoryImage(bytes)),
          );
    }
    return _display(
      card.bytes != null
          ? MemoryImage(card.bytes!)
          : AssetImage(card.assetPath!),
    );
  }

  Widget _display(ImageProvider image) {
    return Image(
      image: image,
      fit: BoxFit.contain,
      semanticLabel: 'Visiting card photo',
      errorBuilder: (context, error, stack) => const Center(
        child: Text('The visiting card could not be displayed.'),
      ),
    );
  }
}

String _cardLoadError(Object error) {
  if (error is StorageException) {
    if (error.statusCode == '401') {
      return 'Your session has expired. Sign in again to view this card.';
    }
    if (error.statusCode == '403' || error.statusCode == '404') {
      return 'This visiting card is unavailable. Check employee access or contact your administrator.';
    }
  }
  return 'Could not load the visiting card. Please try again.';
}

class VisitingCardPicker extends StatefulWidget {
  const VisitingCardPicker({
    super.key,
    required this.initialCard,
    required this.onChanged,
    required this.onBusyChanged,
    required this.enabled,
    this.label = 'Visiting Card (optional)',
  });

  final VisitingCard? initialCard;
  final ValueChanged<VisitingCard?> onChanged;
  final ValueChanged<bool> onBusyChanged;
  final bool enabled;
  final String label;

  @override
  State<VisitingCardPicker> createState() => _VisitingCardPickerState();
}

class _VisitingCardPickerState extends State<VisitingCardPicker> {
  bool _busy = false;
  String? _error;

  Future<void> _pick(
    FormFieldState<VisitingCard> field,
    ImageSource source,
  ) async {
    if (_busy || !widget.enabled) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    widget.onBusyChanged(true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 88,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 10 * 1024 * 1024) {
        if (mounted) {
          setState(() => _error = 'Choose an image smaller than 10 MB.');
        }
        return;
      }
      final bytes = await file.readAsBytes();
      final mimeType = lookupMimeType('', headerBytes: bytes);
      if (!const {
        'image/jpeg',
        'image/png',
        'image/webp',
        'image/gif',
      }.contains(mimeType)) {
        if (mounted) {
          setState(() => _error = 'Choose a JPG, PNG, WebP or GIF image.');
        }
        return;
      }
      // Confirm the browser can decode the image before replacing the old card.
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 128);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (!mounted) return;
      final cropped = await cropCard(bytes);
      if (!mounted) return;
      final croppedType = lookupMimeType('', headerBytes: cropped);
      final card = VisitingCard.upload(
        cropped.length <= 10 * 1024 * 1024 ? cropped : bytes,
        cropped.length <= 10 * 1024 * 1024
            ? croppedType ?? mimeType!
            : mimeType!,
        const Uuid().v4(),
      );
      field.didChange(card);
      widget.onChanged(card);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = source == ImageSource.camera
            ? 'Camera unavailable or image unreadable. Try Gallery / Upload.'
            : 'Could not read the image. Try a JPG, PNG or WebP file.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusyChanged(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => FormField<VisitingCard>(
    initialValue: widget.initialCard,
    builder: (field) {
      final enabled = widget.enabled && !_busy;
      final card = field.value;
      final message = _error ?? field.errorText;
      final compact = MediaQuery.sizeOf(context).width < 600;
      final actionStyle = compact
          ? OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
            )
          : null;
      final preview = DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.background,
          border: Border.all(
            color: field.hasError ? AppTheme.error : AppTheme.line,
          ),
          borderRadius: AppTheme.radius,
        ),
        child: AspectRatio(
          aspectRatio: 1.85,
          child: card == null
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.credit_card_outlined,
                      size: 32,
                      color: AppTheme.muted,
                    ),
                    SizedBox(height: 8),
                    Flexible(
                      child: Text(
                        'No visiting card selected',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.muted),
                      ),
                    ),
                  ],
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: AppTheme.radius,
                      child: CardPhoto(card),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton.filled(
                        tooltip: 'Remove image',
                        onPressed: enabled
                            ? () {
                                field.didChange(null);
                                widget.onChanged(null);
                                setState(() => _error = null);
                              }
                            : null,
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
        ),
      );
      final camera = OutlinedButton.icon(
        style: actionStyle,
        onPressed: enabled ? () => _pick(field, ImageSource.camera) : null,
        icon: const Icon(Icons.photo_camera_outlined, size: 19),
        label: const Text(
          'Camera',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
      final gallery = OutlinedButton.icon(
        style: actionStyle,
        onPressed: enabled ? () => _pick(field, ImageSource.gallery) : null,
        icon: const Icon(Icons.image_outlined, size: 19),
        label: Text(
          compact ? 'Gallery' : 'Gallery / Upload',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.credit_card_outlined,
                color: AppTheme.blue,
                size: 21,
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  widget.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (compact)
            Row(
              children: [
                Expanded(child: preview),
                const SizedBox(width: 10),
                SizedBox(
                  width: 116,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [camera, const SizedBox(height: 8), gallery],
                  ),
                ),
              ],
            )
          else ...[
            preview,
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [camera, gallery]),
          ],
          if (_busy) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(
              semanticsLabel: 'Reading visiting card',
            ),
          ],
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(color: AppTheme.error)),
          ],
        ],
      );
    },
  );
}
