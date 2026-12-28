import 'package:flutter/material.dart';

import 'seed.dart';
import 'sync/clock.dart';
import 'sync/repository.dart';
import 'sync/server.dart';
import 'ui/inspection_screen.dart';

void main() => runApp(const FieldnoteApp());

class FieldnoteApp extends StatefulWidget {
  const FieldnoteApp({super.key, this.latency = const Duration(milliseconds: 350)});
  final Duration latency;

  @override
  State<FieldnoteApp> createState() => _FieldnoteAppState();
}

class _FieldnoteAppState extends State<FieldnoteApp> {
  late final _server = SimulatedServer(latency: widget.latency);
  late final _repository = InspectionRepository(_server, HybridClock('phone'));

  @override
  void initState() {
    super.initState();
    seedServer(_server);
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fieldnote',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter',
        scaffoldBackgroundColor: paper,
        colorScheme:
            ColorScheme.fromSeed(seedColor: blue, surface: paper, onSurface: navy),
      ),
      home: InspectionScreen(
        repository: _repository,
        server: _server,
        officeClock: HybridClock('office'),
      ),
    );
  }
}
