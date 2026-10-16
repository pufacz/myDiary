import 'package:flutter/material.dart';

import '../models/note_image.dart';
import '../services/photo_storage.dart';

/// Full-screen photos: swipe between them, pinch or double-tap to zoom.
class PhotoViewerScreen extends StatefulWidget {
  final List<NoteImage> images;
  final int initialIndex;

  const PhotoViewerScreen({
    super.key,
    required this.images,
    this.initialIndex = 0,
  });

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);
  late int _page = widget.initialIndex;
  bool _zoomed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.images.length;
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black38,
        foregroundColor: Colors.white,
        title: count > 1 ? Text('${_page + 1} / $count') : null,
      ),
      body: PageView.builder(
        controller: _controller,
        // Panning a zoomed photo must not flip to the next one.
        physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
        itemCount: count,
        onPageChanged: (page) => setState(() => _page = page),
        itemBuilder: (context, index) => _ZoomablePhoto(
          imagePath: widget.images[index].imagePath,
          onZoomChanged: (zoomed) {
            if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
          },
        ),
      ),
    );
  }
}

class _ZoomablePhoto extends StatefulWidget {
  final String imagePath;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomablePhoto({required this.imagePath, required this.onZoomChanged});

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  final _transform = TransformationController();
  TapDownDetails? _doubleTapDown;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _reportZoom() =>
      widget.onZoomChanged(_transform.value.getMaxScaleOnAxis() > 1.01);

  void _toggleZoom(TapDownDetails details) {
    if (_transform.value.getMaxScaleOnAxis() > 1.01) {
      _transform.value = Matrix4.identity();
    } else {
      final p = details.localPosition;
      _transform.value = Matrix4.identity()
        ..translateByDouble(-p.dx * 1.5, -p.dy * 1.5, 0, 1)
        ..scaleByDouble(2.5, 2.5, 1, 1);
    }
    _reportZoom();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return GestureDetector(
      onDoubleTapDown: (details) => _doubleTapDown = details,
      onDoubleTap: () {
        final details = _doubleTapDown;
        if (details != null) _toggleZoom(details);
      },
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 5,
        onInteractionEnd: (_) => _reportZoom(),
        child: Center(
          child: Image.file(
            PhotoStorage.instance.fileFor(widget.imagePath),
            fit: BoxFit.contain,
            // Enough detail to zoom in without decoding a 50 MP original.
            cacheWidth: (media.size.width * media.devicePixelRatio * 2).round(),
            errorBuilder: (context, error, _) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 64,
            ),
          ),
        ),
      ),
    );
  }
}
