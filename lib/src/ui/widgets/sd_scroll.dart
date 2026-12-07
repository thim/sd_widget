import 'package:flutter/material.dart';

import 'package:sd_widget/src/core/sd_registry.dart';
import 'package:sd_widget/src/ui/sd_data_builder.dart';
import 'package:sd_widget/src/ui/widgets/decoder.dart';
import 'package:sd_widget/src/ui/widgets/sd_common.dart';

class SDScroll implements BaseJsonWidget {
  final Map args;
  final JsonViewDataBuilder data;

  SDScroll(this.args, JsonViewRegistry registry) : data = childrenOf(args, registry);

  @override
  Widget build(BuildContext context) {
    final axis = decodeAxis(args["axis"]) ?? Axis.horizontal;

    return SingleChildScrollView(
        padding: decodeEdgeInsetsGeometry(args["padding"]),
        scrollDirection: axis,
        child: axis == Axis.horizontal
            ? Row(
                children: data.builds(context),
              )
            : Column(
                children: data.builds(context),
              ));
  }
}
