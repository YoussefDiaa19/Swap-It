import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// Safe `Provider.of<T>` helpers so pages work both inside the root
/// `MultiProvider` and when pumped standalone in isolated widget tests.
T? maybeWatch<T>(BuildContext context) {
  try {
    return context.watch<T>();
  } on ProviderNotFoundException {
    return null;
  }
}

T? maybeRead<T>(BuildContext context) {
  try {
    return context.read<T>();
  } on ProviderNotFoundException {
    return null;
  }
}
