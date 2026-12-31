# Flight app roadmap

Each milestone leaves a runnable app and uses the smallest practical branch or change set. Implementation is approved. Feature releases require explicit approval before publishing. The [ForeFlight capability inventory](PARITY.md) extends the release roadmap and maps published capabilities to acceptance criteria.

## Phase 1. One offline vertical slice

Target about 4–8 engineer-weeks, included in Release 1. Use a Seattle sectional fixture and a small airport dataset generated directly from FAA inputs. Start on day one with Linux, Windows, macOS, Android and web builds, plus an unsigned iOS simulator build on macOS. Use hosted or local runners already available for the project and confirm signing/distribution separately. Add a repeatable GPS simulator with synthetic time-stamped fixes and transport fixtures. Desktop supports mouse and keyboard from the first map branch.

The preview contains a central Puget Sound chart crop, an offline calculator, and a region picker with a bundled fictional airport directory. The directory supports offline lookup by name or sample ID and shows sample runway details or explicit unavailable fields. Verified regional downloads and updates, FAA airport ingestion, and GPS replay remain open. The browser build opens directly from Pages when deployed and uses the same planning interface as the native builds.

Acceptance:

- Fresh installs can select a region and download, verify, activate and display a sectional and search nearby airports. Offline relaunch works with the complete shell, chart, airport data and a GPS replay, including reopening an installed browser app after process restart.
- Forced cancellation, process death, corrupt byte ranges, low disk or quota and unsupported schema preserve the prior verified generation. Stage a future cycle, simulate its effective UTC time offline, and verify that it activates exactly once. The UI shows readiness for one known area, with explicit stale/expired/missing/failed states where applicable.
- Build checks run on Linux, Windows, macOS, Android, web and unsigned iOS on every change. Include Dart format, strict analysis, core tests and smoke builds. Record Phase 1 desktop and Android baseline charts. Add native GPS fixes on reference hardware as soon as it is available.
- Drive web and Linux platform gaps to closure early. Run region-sized browser OPFS/cache tests on supported browser engines, collect Linux timings on bare metal, and run native location adapter status/recovery checks on actual target devices. Known day-one limits stay visible in the app and release notes. [Platform report](PLATFORM.md) · [Spike results](SPIKES.md)

## Release 1. Dependable VFR map

| Reviewable slices | Acceptance |
| --- | --- |
| Sectionals, position and instruments | Flight-safe ownship freshness and lost-fix status from replay and real providers. Configurable strip, units and track vector. Consistent chart dates and coverage indicia. Drag and pinch, keyboard/mouse equivalents, large controls and night mode tested by pilots. |
| Regional downloads | Offer a region near a usable fix and allow manual selection. Respect region and disk settings and Wi-Fi-only policy where detectable. Fetch future editions when published and activate verified editions offline at the official effective time. Verify metered, quota, background/resume and multi-cycle cases. |
| Airports, direct-to and route editing | Search identifiers and names, see runways, frequencies and sourced fuel availability, find nearest airports, enter and drag route legs. Verify ambiguous IDs, unavailable fuel, invalid route input and independent distance/bearing reference vectors. |
| Weather and TFRs | METAR, TAF, category colors, PIREPs, AIRMETs/SIGMETs with issue/validity and source. Render active and upcoming TFRs, altitude bands and schedule, with tap-for-text and position/route conflict advisories. Validate completeness, vertical references, validity windows, offline status and time rollovers. FAA feed access and approved republication are gates for real TFR operations. |

Release gate: review a preflight workflow with pilots, then exercise a representative flight in simulation, on the ground and with approved test procedures. Audit all supported region packages for effective periods, source coverage and chart seams. U.S. regions may be rolled out separately and individually labeled. Run the performance and unknown-data checks below.

## Release 2. Planning and IFR

| Reviewable slices | Acceptance |
| --- | --- |
| Approaches and diagrams | Open published PDFs offline, page/zoom and display effectivity. Approach ownship appears only on independently checked plan-view transforms and within their bounds. Any diagram with a derived transform has an explicit validation record. Include Linux and browser viewer tests. |
| Navigation procedures | Use cycle-matched NASR/CIFP to represent airways, SIDs, STARs, and procedures. Validate transitions and supported ARINC leg types against official diagrams and references. Mark incomplete/unsupported procedures clearly. |
| Planning and aircraft performance | Winds aloft, altitude suggestions, fuel/time estimates and navlog. Aircraft profiles, weight and balance and runway performance against the applicable POH tables and input limits. Prescribed limits, units, conditions and applicability visible in UI. |
| Briefing and NOTAMs | Route synopsis covering weather, TFRs, and FAA NOTAMs including runway/taxiway closures, with links or original text and age. Compare sample briefings against official records, preserve cancellations/replacements and highlight stale/missing sections. Complete NMS authorization and evaluate closure data coverage before launch. |

## Release 3. In-flight awareness

| Reviewable slices | Acceptance |
| --- | --- |
| Traffic and FIS-B | Receive real native GDL90 and replay synthetic frames. Check framing, malformed packets, receive ages, partial products, duplicate traffic, source dropouts and reconnect. Show receiver status and distinguish unavailable coverage. Verify night and performance behavior with traffic/radar overlays. |
| Terrain, obstacles and glide | Use versioned and datum-known elevation and obstacle data. Validate shading, airspace proximity, terrain lookahead, glide area and emergency nearest suitable landing against reviewed fixtures. Blank coverage and uncertain winds/vertical references stay conspicuous. |
| Runways and flights | Validate runway callouts with actual position error and runway geometry, including parallel/taxiway cases. Exercise offline track recording, automatic local logbook, crash recovery and replay. Keep recordings local and provide explicit export controls. |

Synthetic vision, 3D, sync, filing, avionics transfer and other ForeFlight capabilities are now tracked in the [capability inventory](PARITY.md). Schedule the operational and partner-dependent work behind the platform, authorization, data and safety gates for each feature.

## Performance and safety gates

| Target | Measurement |
| --- | --- |
| Cold start under 2 s | Installed-data process launch to first interactive map frame with local chart visible. Measure p95 over 30 process-cold runs on a low-end Android tablet and a mid-range laptop. Track first install, OS-cold and web engine download separately. |
| 60 fps map with layers | Profile a fixed 60-second scripted pan/zoom at 60 Hz. Use region tiles and documented dense weather/traffic fixtures. Track frame intervals, UI and raster p95/p99, missed vsyncs and tile blanks, and examine sustained slowdown. Aim for p95 within 16.7 ms and at least 99% of present intervals within the frame budget on reference hardware. Synthetic traffic exercises the renderer before live ADS-B ships. |
| Search under 100 ms | Measure keystroke to visible results p95 against the shipped index, with map active, across airport names, identifiers, misses and waypoints. Include cold and warm queries. |
| No network work stalls the UI | Exercise timeouts, outage and user-triggered reloads while moving the map. Measure main-thread/Flutter frame timing during package download, decompression, import and cancellation. |
| Power and failure states | Track CPU, frame wakeups and battery change with controlled brightness, location mode and fixtures. Compare repeatable stationary and in-motion runs before setting a numeric battery budget. Fault-inject feed, GPS, clock and storage gaps, and verify clear visuals and alerts. |

CI uploads timing artifacts from reproducible smoke and benchmark runs; noisy hosted virtualization is useful for regressions. Use dedicated reference-device runs for release thresholds and establish a baseline before enforcing budgets. Tests include pure-Dart known-value fixtures, ingestion golden files, screenshot/accessibility review, simulated GPS and GDL90, and build-time licensing checks. No performance threshold is considered met by an isolated Phase 0 probe.
