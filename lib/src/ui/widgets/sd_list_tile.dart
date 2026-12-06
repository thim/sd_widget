import 'package:flutter/material.dart';

import 'package:sd_widget/src/core/sd_registry.dart';
import 'package:sd_widget/src/ui/sd_data_builder.dart';
import 'package:sd_widget/src/ui/widgets/sd_common.dart';

class SDListTile implements BaseJsonWidget {
  final Map args;
  final JsonViewRegistry? registry;

  SDListTile(this.args, [this.registry]);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(replace('title')),
      subtitle: Text(replace('subtitle')),
      trailing: Text(replace('trailing')),
    );
  }

  /// `"$title"` (item_data antigo) ou campos `$item.campo` dos dados.
  String replace(String key) => resolveText(args[key], args, registry);
}
