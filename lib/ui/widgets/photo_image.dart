import 'dart:io';

import 'package:flutter/widgets.dart';

/// Loads a photo scaled down to about the size it is shown at.
///
/// A 12 MP photo takes roughly 48 MB once decoded, so showing full-size photos
/// in small slots quickly exhausts memory. [logicalSize] is the longest side of
/// the slot. The extra margin keeps cropped 16:9 photos sharp.
ImageProvider photoImage(
  BuildContext context,
  String photoPath, {
  required double logicalSize,
}) {
  final pixels =
      (logicalSize * MediaQuery.devicePixelRatioOf(context) * 1.8).ceil();
  return ResizeImage(
    FileImage(File(photoPath)),
    width: pixels,
    height: pixels,
    policy: ResizeImagePolicy.fit,
  );
}
