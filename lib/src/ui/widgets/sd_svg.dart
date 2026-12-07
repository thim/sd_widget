import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import 'package:sd_widget/src/ui/sd_data_builder.dart';
import 'package:sd_widget/src/ui/widgets/parser.dart';

const _base64Image = "data:image/svg+xml;base64,";

class SDSVG implements BaseJsonWidget {
  final Map args;

  SDSVG(this.args);

  @override
  Widget build(BuildContext context) {
    final w = parseDouble(args['width']);
    final h = parseDouble(args['height']);
    final picture = _picture();
    // Caixa exata pedida (o SvgPicture sozinho recalcula pela proporção).
    if (w == null && h == null) return picture;
    return SizedBox(width: w, height: h, child: picture);
  }

  Widget _picture() {
    final image = args['img'] as String?;
    final url = args['url'] as String?;

    if (url != null) return SvgPicture.network(url, fit: BoxFit.contain);

    if (image != null && image.startsWith(_base64Image)) {
      return SvgPicture.memory(
        base64Decode(image.replaceFirst(_base64Image, "")),
        fit: BoxFit.contain,
      );
    }

    if (image != null) return SvgPicture.string(image, fit: BoxFit.contain);

    return const SizedBox.shrink();
  }
}
