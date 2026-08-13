# Changelog

## Unreleased

### Added
- Initial extraction from TheTimeTravel as a consumable package.
- `TimeStoreCore`, `TimeStoreUI`, and `ComposableTimeStore` products.
- Session export via `exportText()`.
- Drag-to-reposition for the overlay.
- macOS support for the recording and export layers.
- CI (`.github/workflows/ci.yml`): package tests on iOS and macOS (debug and
  release), the `TimeStoreCore`/`TimeStoreUI` layering guard, a TCA
  compatibility matrix (floor, latest, and a non-blocking `main`), the
  Examples UI test job, and a DocC build. Every test job asserts an exact
  test count rather than trusting exit status alone, since this package has
  previously shipped a broken overlay behind a green suite.
