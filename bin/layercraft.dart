import 'dart:io';

import 'package:layercraft/src/cli.dart';

Future<void> main(List<String> arguments) async {
  exit(await runLayercraft(arguments));
}
