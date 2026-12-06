import 'package:flutter/material.dart';
import 'package:sd_widget/src/core/sd_action.dart';
import 'package:sd_widget/src/core/sd_registry.dart';
import 'package:sd_widget/src/ui/sd_data_builder.dart';
import 'package:sd_widget/src/ui/widgets/sd_common.dart';

enum ButtonStyle { elevated, filled, outline, text }

class SDButton implements BaseJsonWidget {
  final Map args;

  final ActionCallback? actionCallback;

  final JsonViewRegistry? registry;

  SDButton(this.args, this.actionCallback, [this.registry]);

  @override
  Widget build(BuildContext context) {
    final style = decodeStyle(args["style"]) ?? ButtonStyle.filled;

    final action = SDAction.fromMap(args["action"]);

    void click() {
      if (action != null) {
        actionCallback?.call(action);
      }
    }

    final label = Text(resolveText(args['text'], args, registry));
    switch (style) {
      case ButtonStyle.elevated:
        return ElevatedButton(onPressed: click, child: label);
      case ButtonStyle.filled:
        return FilledButton(onPressed: click, child: label);
      case ButtonStyle.outline:
        return OutlinedButton(onPressed: click, child: label);
      case ButtonStyle.text:
        return TextButton(onPressed: click, child: label);
    }
  }
}

ButtonStyle? decodeStyle(String? value) {
  final map = {
    'elevated': ButtonStyle.elevated,
    'filled': ButtonStyle.filled,
    'outline': ButtonStyle.outline,
    'text': ButtonStyle.text,
  };

  return map[value];
}
