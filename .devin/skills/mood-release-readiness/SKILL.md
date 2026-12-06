---
name: mood-release-readiness
description: Check Mood release readiness across CI, signing secrets, versioning, privacy policy, store assets, legal constraints, Android artifacts, and iOS publishing limitations
allowed-tools:
  - read
  - grep
  - glob
  - exec
triggers:
  - user
  - model
---

# Mood release readiness playbook

Use this skill before release candidates, store publication work, signing/CI changes, version bumps, privacy-policy updates, or release audits.

Do not publish, tag, push, upload, rotate secrets, or perform real store actions without explicit user confirmation for that specific action.

## Canonical references

- Release guide: `docs/release.md`
- CI: `.github/workflows/ci.yml`
- Store copy/assets checklist: `docs/store-listing.md`
- Privacy policy: `docs/privacy-policy.md`, `docs/privacy-policy.html`
- Version: `pubspec.yaml`

## Release checklist

### Product and legal

- Application id is `app.mood.reader`; do not change it after first publication.
- Privacy policy contact is real, in-app/docs/html versions are synchronized, and the policy has a public URL.
- Store screenshots and demo books use public-domain or otherwise legally safe content.
- Data safety story remains accurate: no analytics, no accounts, no data leaving the device.
- Open-source licenses for libraries and fonts are represented where required.

### Version and build

- `pubspec.yaml` version and build number are correct; Android `+N` versionCode increases monotonically.
- `flutter analyze` and `flutter test` pass.
- Android debug/release artifacts build when appropriate.
- iOS expectations are explicit: unsigned local/CI debug builds are not store release proof.
- Any manual QA performed is recorded by device/OS/app version.

### Signing and CI

- Local `android/key.properties` and keystores are never committed or printed.
- CI uses GitHub Secrets only; secret names match `.github/workflows/ci.yml` and `docs/release.md`.
- Missing secrets must fail early with understandable errors.
- Release artifacts are the expected AAB/APK paths from the workflow.

### Store readiness

- `docs/store-listing.md` is current.
- Icon, splash, screenshots, descriptions, rating questionnaire, and privacy URL are ready.
- Google Play, RuStore, and App Store requirements are tracked separately; do not treat one store's readiness as another's.

## Agent behavior during release work

1. Read `docs/release.md` before changing CI/signing documentation.
2. Use `/mood-verify` before declaring release readiness.
3. Never expose secret values in logs, files, screenshots, or conversation.
4. Distinguish automated evidence from owner-only tasks such as paid accounts, store consoles, and final publication.
5. If a release blocker is outside the agent's control, list it as an explicit owner action rather than hiding it.
