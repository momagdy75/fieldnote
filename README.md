# Fieldnote

An inspection checklist that keeps working with no signal, then merges cleanly with what the office changed in the meantime. Built with Flutter.

**[Try the live demo](https://momagdy75.github.io/fieldnote/)** in your browser. Nothing to install.

<img src="docs/offline.png" width="300" alt="Fieldnote working offline with three changes waiting to sync">

Turn the network switch off, mark a few checks, press "Simulate an office edit", then turn it back on. Both sets of changes survive.

## How syncing works

1. **Every edit is local first.** It shows at once and goes into an outbox. The screen never waits for the network.
2. **Edits merge per field.** If you fail an item while the office adds a note to it, you keep both. Only edits to the *same* field compete, and the later one wins.
3. **"Later" doesn't trust the phone's clock.** Stamps come from a [hybrid logical clock](lib/sync/clock.dart), so a phone with the wrong time can't lose its own newer edits after a sync.

Merging gives the same result in any order, and receiving a change twice does no harm. The tests check this by shuffling and duplicating the same changes 25 times.

## Structure

```
lib/sync   clock, document, outbox and server contract, plain Dart
lib/ui     the checklist
lib/seed   demo data
```

## Run it

```bash
flutter pub get
flutter run
flutter test
```

## Limits

The server is simulated in memory, and the outbox isn't saved to disk yet, so closing the app clears it. A real deployment needs a `SyncServer` implementation and a local database.

MIT licensed. The Inter font is under the SIL Open Font License.
