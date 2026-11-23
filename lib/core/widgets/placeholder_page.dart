import 'package:flutter/material.dart';

/// Stands in for screens that are not built yet. See docs/design for the target UI.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(child: Text('TODO: $title')),
  );
}
