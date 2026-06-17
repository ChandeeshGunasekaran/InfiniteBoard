import 'package:flutter/material.dart';
export 'package:intl/intl.dart';

void showSnackbar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

// Ignore missing backend connections for offline apps
dynamic getJsonField(dynamic response, String jsonPath) => null;
