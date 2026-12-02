# App Store Review Notes

Paste the section below into App Store Connect → App Review Information → Notes
for every submission. It is written to answer Guideline 5.6.0 directly: an
earlier build was rejected three times because reviewers could not confirm that
the app has no server-side content gating.

---

## Notes for the reviewer

RealWuhan is a fully offline city guide for travellers in Wuhan. Nothing in the
app requires a network connection, an account, a purchase or an unlock code.

**No network access.** The app makes no HTTP requests. Every article, place,
phrase, metro line, tip and photo is compiled into the app bundle at build time
and loaded from disk. There is no download, refresh, sync or "restore" code
path, and no hidden or reviewer-specific mode: what you see on first launch is
the complete product.

**No server-gated functionality.** Content is not fetched per user and there is
no feature that becomes available after approval. Place data, article bodies and
all 345 photographs ship inside the binary.

**No account, no purchase, no subscription.** The app has no sign-in, no in-app
purchase, no subscription and no advertising SDK.

**Location, if you allow it.** The Places tab offers a "Nearest first" sort. If
you grant When In Use permission the app reads a single location fix to compute
distances; it never requests continuous location, never records a location
history and never transmits anything. Declining the prompt leaves every screen
fully usable.

**External link.** Article detail has an "Open on realwuhan.com" button. It opens
the same article in Safari for readers who want the full web version with
comments and updates. It is a plain `openURL` call to a public web page, not an
account portal, store, or unlock mechanism. The app remains complete without it.

**Suggested test path.** Launch the app and walk the five tabs: Home, Stories,
Places, Survival, Plan. Open any story from Stories to check body rendering and
photography, then visit Plan and create a trip to check the local itinerary
planner. Enabling Airplane Mode changes nothing except that the optional
realwuhan.com link stops loading.

---

## Build metadata to verify before upload

- `CFBundleVersion` must equal the value of `CURRENT_PROJECT_VERSION` in
  `project.yml`. XcodeGen rewrites `RealWuhan/Info.plist`, so the plist must
  reference `$(CURRENT_PROJECT_VERSION)` rather than a literal number.
- `RealWuhan/PrivacyInfo.xcprivacy` must be present in the app bundle. It
  declares the UserDefaults (CA92.1) and file-timestamp (C617.1) required-reason
  APIs. Missing it produces ITMS-91053 on upload.
- Export compliance is already answered in the plist
  (`ITSAppUsesNonExemptEncryption = false`).
