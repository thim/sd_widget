import 'package:flutter/material.dart';

import 'package:sd_widget/src/core/sd_list_builder.dart';
import 'package:sd_widget/src/core/sd_registry.dart';
import 'package:sd_widget/src/ui/sd_data_builder.dart';

/// Lista do tipo `list_builder`, alimentada por um [ListBuilder] em Dart.
///
/// Obsoleta: use `repeat` com `"lazy": true`, que lê os itens dos dados da tela
/// e aceita `$item.campo` em qualquer texto. Continua registrada para não
/// quebrar telas existentes.
class SDListBuilder implements BaseJsonWidget {
  final Map args;
  final JsonViewDataBuilder viewData;
  final ListBuilder listBuilder;

  SDListBuilder(this.args, this.listBuilder, JsonViewRegistry registry) : viewData = JsonViewDataBuilder(registry);

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: listBuilder.count(args["id"]),
      itemBuilder: (context, index) {
        final builder = args['builder'];

        if (builder is Map) {
          builder['item_data'] = listBuilder.builder(args["id"], index);
        }
        final viewBuilder = viewData.createBuilder(builder);
        if (viewBuilder is! BaseJsonWidget) return const SizedBox.shrink();
        return viewBuilder.build(context);
      },
    );
  }
}
