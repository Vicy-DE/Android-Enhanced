# Todo: Remove Info App and Auditor

**Created:** 2026-03-22
**Requirement:** [Req #8 — Remove Info App and Auditor](../Requirements/requirements.md)
**Status:** In Progress

---

## Tasks

- [ ] Remove `external/Auditor` project entry from `platform_manifest/default.xml`
- [ ] Remove `external/Info` project entry from `platform_manifest/default.xml`
- [ ] Search product makefiles for `Auditor` and `Info` in `PRODUCT_PACKAGES` and remove
- [ ] Search for hard dependencies (imports, intents, content providers) on either app
- [ ] Build passes with apps removed
- [ ] Flashed and verified on Pixel 10
- [ ] SELinux: no new denials
- [ ] CHANGE_LOG.md updated

---

## Notes

- The Auditor app performs hardware attestation against GrapheneOS's keys. Since this mod uses custom AVB signing keys, the Auditor would report failures anyway — removing it avoids user confusion.
- The Info app displays GrapheneOS-specific information. It will be replaced by the custom updater app's status screen.
- Manifest entries found in `default.xml`:
  - `<project path="external/Auditor" name="platform_external_Auditor" remote="grapheneos" clone-depth="1"/>`
  - `<project path="external/Info" name="platform_external_Info" groups="pdk-fs" remote="grapheneos" clone-depth="1"/>`
