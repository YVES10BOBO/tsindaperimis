import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../data/models.dart';
import 'pinch_text_size.dart';
import 'road_sign.dart';

/// The picture of a question or lesson. Photos use the whole width of the card
/// and open full screen (pinch to zoom) when tapped. Signs drawn by the app
/// keep their small size, because they are already clear.
class QuestionPicture extends StatelessWidget {
  const QuestionPicture({
    super.key,
    this.type,
    this.imagePath,
    this.label,
    required this.signSize,
    this.photoHeight = 190,
  });

  final SignType? type;
  final String? imagePath;
  final String? label;

  /// Size of a drawn sign (no photo).
  final double signSize;

  /// Greatest height of a photo.
  final double photoHeight;

  @override
  Widget build(BuildContext context) {
    if (imagePath == null || imagePath!.trim().isEmpty) {
      return Center(
          child: RoadSignVisual(type: type, size: signSize, label: label));
    }
    return Semantics(
      button: true,
      label: "Kanda urebe ifoto nini",
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: Stack(
          children: <Widget>[
            RoadSignVisual(
              type: type,
              imagePath: imagePath,
              size: photoHeight,
              width: double.infinity,
              label: label,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                    color: AppColors.primary, shape: BoxShape.circle),
                child: const Icon(Icons.zoom_in, color: Colors.white, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    // Here two fingers enlarge the picture, not the text.
    PinchTextSize.paused++;
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => Dialog.fullscreen(
        backgroundColor: Colors.white,
        child: SafeArea(
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (_, BoxConstraints box) => InteractiveViewer(
                    maxScale: 5,
                    child: Center(
                      child: RoadSignVisual(
                        type: type,
                        imagePath: imagePath,
                        size: box.maxHeight,
                        width: box.maxWidth,
                        label: label,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  tooltip: 'Funga',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              const Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: IgnorePointer(
                  child: Text(
                    'Koresha intoki ebyiri wagure ifoto',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    PinchTextSize.paused--;
  }
}
