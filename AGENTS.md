# Flight App

- Keep a pure Dart domain in `packages/flight_core`. Keep Flutter and platform I/O in `apps/flight_app` and use injected ports for platform services.
- Update `ARCHITECTURE.md`, `ROADMAP.md` and `DECISIONS.md` when their contents change. Track ForeFlight capabilities in `PARITY.md`.
- Use one feature or fix per branch. Run format, analysis and tests before handoff. Keep browser, Windows, Linux, macOS, Android and iOS builds in CI.
- Display units, source age and unavailable data explicitly. Test navigation and aircraft calculations against known reference values.
- Get owner approval before deploying, releasing, paying for a service or using material that requires additional permission.
