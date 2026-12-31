# Flight app architecture

Start with a new Flutter app and U.S. data. Use AvareX as a behavioral reference only. See [DECISIONS.md](DECISIONS.md) for the tradeoffs and [ROADMAP.md](ROADMAP.md) for the release gates.

The workspace uses `apps/flight_app` for the Flutter client and its six runners, `packages/flight_core` for pure Dart, and `scripts` for packaging and source-data preparation. GitHub Pages serves the same browser UI from a project subpath. Its service worker verifies and installs a versioned shell and bundled preview chart. The preview airport directory is compiled into the app and uses pure Dart name and identifier matching. Its fictional records have no effective dates and are never drawn onto the sectional. This app-shell cache is separate from the planned regional package catalog and downloader.

The first releases use local profiles, settings and recordings. Accounts, paywalls, cloud sync and AI features are outside scope. The data service distributes public aviation material and keeps any required upstream credentials server-side. Route planning and position processing stay on the device.

## Client boundaries

| Layer | Owns |
| --- | --- |
| Dart core | Navigation math, route geometry, units, weather parsing, ownship freshness, hazard and terrain calculations, aircraft performance, weight and balance. Pure Dart with no Flutter, I/O, platform APIs, or wall clock. Inputs carry timestamps and units. |
| Application and data | Use cases, typed repositories, package installation, source selection, airport and route queries, settings and flight recording. Owns ports for time, position, storage and receiver transport. Publishes immutable snapshots. |
| Platform adapters | File-backed storage, browser storage, native location, browser geolocation, app lifecycle, downloads, connectivity hints, and GDL90 transport. Convert provider-specific accuracy, timestamps and errors at the boundary. Replay implements the same transport interfaces. |
| Flutter UI | Map, charts, position, weather, route editing, controls and accessibility. Feature controllers expose immutable view state through `ChangeNotifier` and `ListenableBuilder`. The app root assembles services with constructor injection. Scope listeners by layer and feature to keep a GPS update from rebuilding the chart or search UI. |

Keep the core in a separate `packages/flight_core` Dart package and enforce the dependency boundary in CI. Start the client as one Flutter project with clear library boundaries. Give the ingestion service its own workspace and deployment lifecycle. Share narrowly scoped manifest and schema fixtures between service and client. Prefer boring, documented formats with compatibility tests.

```mermaid
flowchart LR
    Upstream[FAA / NOAA / USGS] --> Jobs[Scheduled ingestion and validation]
    Jobs --> Store[Versioned manifests and immutable artifacts]
    Store --> Installer[Worker-backed regional install]
    Installer --> Local[Local package catalog and database]
    Local --> App[Application and data]
    GPS[Native / browser GPS or replay] --> App
    App --> Core[Pure Dart core]
    App --> UI[Flutter map and controls]
```

## Chart and data delivery

- Start with scheduled Python ingestion jobs and GDAL/PROJ for source rasters. Serve static manifests and immutable data through HTTPS with HTTP Range and strong ETags. A local static host is sufficient for the first slice. Choose hosting after measuring typical regional and cycle sizes. Maintain a dependency and source-license inventory, including the exact GDAL/PROJ distribution and data grids. [GDAL license](https://gdal.org/en/stable/license.html)
- Clip chart margins to approved neatlines, reproject to a known tile grid and verify landmarks, coverage seams, overzoom and legibility. Use Web Mercator for the first sectional region and WGS84 for navigation. Test northern latitudes and the antimeridian before adding Alaska coverage. Use a `TileSource` contract so the renderer can change independently of the package format.
- Prefer lossless, pre-generated raster tiles for sectionals. Use an immutable per-region SQLite airport catalog with a normalized, indexed identifier/name search, and separate tile shards so the browser never needs to load a whole national database or decode a giant archive in memory. Benchmark native SQLite/MBTiles against smaller web-friendly tile shards before fixing the wire format. Address map tiles as XYZ and explicitly convert to the archive convention when necessary.
- Use upstream bulk data where available. Publish normalized regional weather and a compact TFR snapshot with identifiers, original text, geometry, time windows, altitude references, record-level provenance and feed completeness. A successful, complete empty snapshot is a distinct outcome. If a detail fetch or parse fails, retain valid prior records and mark coverage degraded. Omit any conclusion that a route is clear when coverage is incomplete. Keep credentials server-side. [Data sources](DATA_SOURCES.md)
- Every artifact records source URL, source issue/effective times, retrieval and processing times, coverage, version/revision, minimum reader schema, byte length and SHA-256 digest. Validate schema, plausible coverage and bounds, row counts, coordinate transforms and representative fixtures before publishing. Keep upstream revisions and corrections traceable. Publish only after verification by switching the manifest pointer to existing immutable files. HTTPS authenticates the origin. Digests check bytes against the trusted manifest.

## Offline installation and updates

1. Compare the catalog, effective UTC times, configured regions and storage budget. Reserve space for the installed generation plus its replacement. Offer a manual region selector even if position is unavailable. Show which regions and layers will actually be available offline.
2. Stage immutable artifacts under a new generation ID. Resume by offset with strong ETag and `If-Range`. Restart the staged download if the ETag, length, or `Content-Range` fails validation. Stream verification, decompression and import through a native isolate or a web Worker with bounded chunks and backpressure.
3. Validate each artifact alongside its regional manifest. Keep staged future editions inactive until their effective time. Commit the active generation and layer metadata in one catalog transaction. Existing readers keep their open generation until released. Render the same generation throughout a frame.
4. On native filesystems, close and durably flush staged files, rename within the same volume, then commit the catalog pointer. Validate the underlying file durability guarantees on each OS. In browsers, use OPFS or Cache Storage for committed artifacts and an IndexedDB transaction for the active pointer. Serialize writers across tabs, verify that a generation is readable on reopen, and retain a verified predecessor until safe cleanup. Browser storage APIs span multiple stores, so treat recovery checks as part of the protocol.
5. Exercise crash injection after every write/commit step, low disk/quota, cancellation, concurrent installers, truncated files, imports with newer schemas and activation with the network unplugged. A recovery path must preserve the verified predecessor or present an explicit missing-data state if the platform removed it.

Native foreground refresh operates independently of system background scheduling. Schedule opportunistic refresh where supported and activate a fully staged cycle while offline. Browser and mobile operating systems control background execution. Report pending updates upon launch or resume and respect the user's download settings. Expose manual retry. Define the Wi-Fi-only option per platform and require a user action where the connection type is unavailable.

## Browser and platform scope

- Serve a versioned, custom service worker over HTTPS. Self-host engine, fonts, workers and Wasm. Cache the complete shell separately from installed chart data. Prefer same-origin data and isolation headers if used by the selected SQLite/Flutter configuration. Check startup offline after closing and reopening the browser, upgrades across tabs, real region-sized installs, quota pressure and web-worker performance. Persistent-storage requests can be denied and local data can be removed. Explicitly surface offline readiness and recheck it at startup. [Flutter web FAQ](https://docs.flutter.dev/platform-integration/web/faq) · [Browser quota and eviction](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria)
- Use native SQLite via Drift as the leading client catalog candidate. Prototype Drift's worker-enabled Wasm backend and choose supported browser persistence paths by measurement. Release browser support only with a persistent, worker-backed version that can reopen offline. The documented fallback that puts work on the main thread is unsuitable for imports. [Drift web documentation](https://drift.simonbinder.eu/platforms/web/)
- Start with a foreground position stream and source identity, fix time, accuracy, speed and track. Native location adapters and external inputs can report very different accuracy. Display source and uncertain-fix status. On loss or expiry, remove the live ownship presentation and show a prominent status. An optional last-known fix requires a separate visual treatment and age label. Browser/desktop position is capability-dependent. Keep charts, search and planning usable when there is no fix. [Platform report](PLATFORM.md)
- Use native UDP to receive GDL90 when available. Browser planning and replay can ship independently of live GDL90. Test an optional local or receiver-supplied secure WebSocket bridge against actual receiver, browser and offline-network constraints before promising live browser traffic. Preserve local network permission checks for iOS/iPadOS. [Platform report](PLATFORM.md)
- Preserve original FAA plate PDFs and use a permissive offline viewer candidate with Linux and web support. Georeferencing requires a validated transform and valid plan-view extent for each supported plate. Hide ownship when the transform, point, fix or plate edition falls outside the validated conditions. Airport diagrams default to document display until an independently verified transform is available. [FAA chart georeferencing notice](https://aeronav.faa.gov/content/aeronav/safety_alerts/TERM_16-02_CN_GEO_REF_PDF.pdf)

## Safety and observable performance

- Place an uncertified situational-awareness notice in onboarding, Settings and simulator mode. Distinguish `current`, `stale`, `expired`, `missing` and `failed` for each layer, including pending/future validity and partial coverage where relevant. Display source observation, issue and validity times, and age. Show last successful refresh separately from last attempt. Use source-specific thresholds reviewed before flight testing. Show UTC for official effective windows and preserve explicit units and altitude references such as MSL, AGL and FL.
- Evaluate TFRs at the route ETA and planned altitude, and separately against current position and tracked altitude. Preserve multiple areas, altitude bands and activation windows. Explicitly handle uncertainty, holes, boundaries, schedule changes, corrections, and unknown vertical references. Never infer clearance from absent data. Start with passive advisories and validate alert behavior and false negatives with pilot-reviewed fixtures before enabling in-flight alerts.
- Keep tile decode and cache sizes bounded. Profile chart, weather and traffic layers separately. Use redraws driven by data changes, navigation interactions and scheduled freshness transitions. Keep an instrument strip and a small position painter separate from the tile and static polygon layers. Suspend unneeded animation and work off screen.
- Use seeded test fixtures and original simulator recordings. Freeze the clock and unit conversions in tests. Include WGS84 test vectors, magnetic-versus-true course, dateline and coordinate boundaries, weather UTC rollovers, missing observations, fuel and density limits, and aircraft-specific POH scenarios. Keep units visible in both UI and simulator output. [Release gates](ROADMAP.md)
