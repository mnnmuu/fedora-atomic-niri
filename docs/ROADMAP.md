# Roadmap

M0 and M1 completed on 2026-12-20 ([evidence](BOOTSTRAP.md#first-publication)).
M2 passed locally on 2026-12-20 ([VM evidence and open issues](VM.md#m2-results)).
M2 and scoped M3 merged through PRs #3 and #4. Main validation passed;
see [M3 validation](M3-VALIDATION.md) and the [inventory audit](M3-INVENTORY.md).
Publication of the expanded image remains unapproved.

- M0: Overlay bootstrap docs on upstream template; review conflicts and commit.
- M1: Verify Fedora release/tag and template compatibility; build minimal bootc image, validate, sign and publish testing digest to GHCR.
- M2: Boot in VM and log in through greetd/tuigreet to Niri via UWSM; test lock and session lifecycle.
- M3: Resolve all required package entries; build and verify installed inventory.
- M4: Test portals, keyring, thumbnails, removable storage, audio, clipboard and services.
- M5: Verify firmware, codecs and acceleration on target hardware; record actual results.
- M6: Complete automated validation, SBOM, signing and verification; test rollback in VM.
- M7: Generate installation media; back up user data and obtain approval before physical deployment.
- M8: Enable scheduled builds and reviewed stable promotion; document update and recovery procedures.

Do not mark milestones complete without evidence. Physical tests remain manual unless an appropriate runner is available.
