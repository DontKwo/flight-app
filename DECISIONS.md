# Decisions

The independent Flutter implementation is approved. Effort estimates are planning ranges for one experienced full-time builder, including data ingestion, tests and platform work. They exclude waiting for FAA access, field-test availability and distribution review.

## 001. Independent implementation

Recommend a new app. AvareX’s public checkout has no repository-wide reuse grant and its code is coupled to an app-specific global store, infrastructure and data formats. A file-level BSD-style header does exist and is recorded for provenance. Build the flight app from official specifications, original fixtures and independently licensed packages. Observe AvareX behavior to learn which workflows and failure cases to support. [AvareX review](AVAREX.md) · [AvareX Snap Store listing](https://snapcraft.io/avarex)

| Path | Upside | Estimated effort | Risks |
| --- | --- | --- | --- |
| Fork with written authorization | Reuses mature native workflows and existing feature coverage where the agreement and dependencies permit it. | About 2–5 weeks to stand up and inventory an authorized native fork, then roughly 12–24 more engineer-weeks to replace upstream data, address platform/browser gaps and isolate release-critical behavior. | Written rights and asset provenance are a hard gate. Distributed state changes affect many screens. Account/paywall/cloud integrations, chart assets, native storage and PDF dependencies require audit or replacement. A fork also inherits ongoing merge and regression costs. |
| Independent Flutter app | Controls package provenance, local state, web support and safety semantics from the start. Can ship small vertical slices. | About 4–8 engineer-weeks for a pilot-region offline slice. Roughly 16–28 engineer-weeks total for a field-testable Release 1 candidate. Releases 2 and 3 add multiple months each. | More features to build from scratch. Highest risks are feed authorization and completeness, correct chart transformations and position availability, browser storage and native performance, then per-aircraft and alert validation. |

These ranges overlap. A fork would become worth reconsidering only if authorization covers the actual code/assets needed and a spike proves the retained architecture and data path can meet the release gates. A working AvareX build by itself would verify neither condition.

## 002. Flutter and Dart

Use a pinned Flutter stable SDK and pure Dart domain. Flutter gives one UI toolchain across every required target, including a macOS-hosted iOS/iPadOS build. A browser-first UI with native wrappers shifts desktop/mobile rendering and receiver/location integration into bridges. Separate native UI stacks multiply UI and accessibility work. Neither has demonstrated a better fit across all targets for this project. [Flutter supported platforms](https://docs.flutter.dev/reference/supported-platforms)

Start with BSD-licensed `flutter_map` for raster rendering and a custom tile provider. Keep Drift and SQLite as catalog candidates, with native file access and browser workers behind data interfaces. Use `ChangeNotifier` with immutable snapshots and constructor injection for UI state. Assess `pdfrx`/PDFium and PDF.js before Release 2, including platform artifacts and notices. Isolate the data pipeline in Python/GDAL, and pin dependency versions after a licensing and compatibility review. No paid SDK, vendor basemap, or hosted service is required for the first slice. [flutter_map license](https://pub.dev/packages/flutter_map/license) · [Drift license](https://pub.dev/packages/drift/license) · [SQLite copyright](https://sqlite.org/copyright.html) · [Platform report](PLATFORM.md)

## 003. Data and platform validation drive release scope

Start development with the Seattle sectional and an original fictional airport directory. The directory tests offline lookup without implying FAA coverage or adding fictional points to the chart. Seattle is a provisional test region and can be swapped for the owner's preferred region. Expand by chart and airport coverage after checking seams, cycle transitions and regional storage budgets. Constrain catalog metadata, worker imports and recovery behavior before enabling automatic chart updates. [Data-source review](DATA_SOURCES.md)

Ship a browser planning and offline map experience only after verifying supported browser persistence and reload behavior. Label position availability on every platform. Gate live browser GDL90 separately. Keep FAA TFR availability visible, including when data is missing, partial, or too old. A verified supported feed and distribution terms are Release 1 gates for operational TFR alerts. Begin the FAA NMS-API application early. [FAA NMS access](https://nms.aim.faa.gov/) · [FAA NOTAM FAQ](https://www.faa.gov/about/initiatives/notam/faqs)

## 004. Phase 1 approval and owner input

The owner can answer these questions when available.

1. Which airport or test area should be the first region for hands-on checks? The proposed fixture is Seattle and nearby airports.
2. Which low-end Android tablet, laptop, and iPad or GPS receiver can we use as acceptance hardware? Model, OS and receiver connection matter.
3. Will the app be private, publicly distributed or potentially commercial? Who will be the FAA NMS-API applicant and own the operating account for the data service? These choices affect permissions and distribution.
4. Which aircraft and POH revision can you provide for Release 2 weight, balance and runway-performance validation? Identify any restriction on use of the document or fixture.
