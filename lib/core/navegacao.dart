import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

void voltarAfest(BuildContext context, {String fallback = '/inicio'}) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  context.go(fallback);
}
