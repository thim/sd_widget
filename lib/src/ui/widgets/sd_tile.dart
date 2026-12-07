import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import 'package:sd_widget/src/core/sd_registry.dart';
import 'package:sd_widget/src/ui/sd_data_builder.dart';
import 'package:sd_widget/src/ui/widgets/sd_common.dart';
import 'package:sd_widget/src/ui/widgets/decoder.dart';
import 'package:sd_widget/src/ui/widgets/parser.dart';

const Color grey50 = Color(0xFFF2F2F2);
const Color grey500 = Color(0xFF717171);
const _base64Image = "data:image/svg+xml;base64,";

class SDTile implements BaseJsonWidget {
  final Map args;
  final JsonViewRegistry? registry;

  SDTile(this.args, [this.registry]);

  @override
  Widget build(BuildContext context) {
    final image = args['img'];
    Uint8List? svg;
    if (image is String) {
      try {
        svg = base64Decode(image.replaceAll(_base64Image, ""));
      } on FormatException catch (e, s) {
        log('Invalid tile image', error: e, stackTrace: s, name: 'SD_TILE');
      }
    }

    return Container(
      height: parseDouble(args['height'], 100.0),
      width: parseDouble(args['width']),
      margin: decodeEdgeInsetsGeometry(args["margin"]),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(8.0)),
        border: Border.all(color: grey50),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.only(
          left: 24.0,
          top: 16.0,
          right: 18.0,
          bottom: 16.0,
        ),
        leading: svg == null ? null : SvgPicture.memory(svg, fit: BoxFit.contain, height: 72.0),
        title: Text(
          resolveText(args["title"], args, registry),
          overflow: TextOverflow.ellipsis,
          maxLines: 3,
        ),
        subtitle: Text(
          resolveText(args["subtitle"], args, registry),
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
        ),
        onTap: () {},
      ),
    );
  }
}
