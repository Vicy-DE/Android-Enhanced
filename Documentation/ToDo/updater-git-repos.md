# Todo: Updater Git Integration + Configurable Repo List

**Created:** 2026-03-22
**Requirement:** [Req #9 — Updater Git Integration](../Requirements/requirements.md), [Req #10 — Configurable Repository List](../Requirements/requirements.md)
**Status:** In Progress

---

## Tasks

- [x] Create `RepoConfig.java` model class
  - [x] JSON serialization/deserialization
  - [x] HTTPS-only URL validation
  - [x] Default repository list (6 GrapheneOS repos)
  - [x] Load/save from SharedPreferences
  - [x] Reset to defaults
- [x] Create `BuildServerClient.java` API client
  - [x] Build status polling (`/api/v1/status`)
  - [x] Build triggering (`/api/v1/trigger`)
  - [x] Repository listing with Git HEAD (`/api/v1/repos`)
  - [x] Commit log retrieval (`/api/v1/repos/{name}/log`)
  - [x] Manifest retrieval (`/api/v1/manifest`)
  - [x] Source sync trigger (`/api/v1/sync`)
  - [x] Repo config update (`/api/v1/repos` POST)
  - [x] Commit hash validation (SHA-1/SHA-256 regex)
  - [x] Branch name sanitization
  - [x] Path traversal prevention
- [x] Update `Settings.java` with UI wiring
  - [x] Build server URL preference (HTTPS validation)
  - [x] API key preference
  - [x] Trigger build button
  - [x] Sync sources button
  - [x] Build status display
  - [x] Repository count summary
  - [x] Reset to defaults button
- [x] Update `res/xml/settings.xml` with new preference sections
- [x] Update `res/values/config.xml` with default repos
- [x] Update `res/values/strings.xml` with new strings
- [x] Update UPDATER.instructions.md with new files
- [ ] Add Req #9 and #10 to requirements.md
- [ ] Build passes with feature integrated
- [ ] Flashed and verified on Pixel 10
- [ ] SELinux: no new denials
- [ ] CHANGE_LOG.md updated

---

## Notes

- Build server API is designed but the server itself is not yet implemented. The client code handles all error cases gracefully.
- Repository URLs are validated client-side (HTTPS only). SSH keys for private repos must be configured server-side only — never stored in the app.
- Git commit hashes are validated against `[0-9a-f]{40,64}` pattern to prevent injection.
- The default repo list matches the repos in `Documentation/REPOS_TO_FORK.md`.
