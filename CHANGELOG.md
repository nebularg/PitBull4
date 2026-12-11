# PitBull4 — Consolidated Changelog

## 2026-12-11 — MoP Classic alternate mana bar login fix

- Preserve the native parent of `PlayerFrameAlternateManaBar` when hiding Blizzard's player frame. Reuse reversible alpha and mouse suppression instead of moving the bar to the shared hidden frame.
- Prevent the missing parent unit token in Blizzard's alternate mana callbacks, reported on MoP Classic 5.5.4 builds 70960 and 71317. Keep native events and vehicle unit references intact.
- Extend offline HideBlizzard regression coverage for parent retention, mana queries, vehicle tokens and restoration. Live client validation remains pending.

## 2026-12-10 — Primary power bar color in shapeshift forms

- Fixed a live player bar that could turn Mana blue while continuing to spend and regenerate Energy in Cat Form. The bar now uses the readable primary resource for its color during combat restrictions. Bear Form uses Rage and caster form uses Mana according to the active profile.
- Corrected the numeric power lookup when the client omits the resource token. It now uses Blizzard's per-client aliases for profile colors and optional power textures, including Energy at ID 3. Special resources can still supply their own RGB.
- Reproduced both color errors in offline Lua tests and verified the fix with 13 client UI snapshots covering Classic Era, Forever, Burning Crusade, Mists, Retail, and archived Cataclysm. The in-game report was on Classic Era 1.15.9 build 71313. Live verification of the hotfix is pending.

## 2026-12-08 — Unified compatibility release candidate (v4.2.50 baseline)

### Action Targeting
- Optional secure target fallback uses a hard target first and the native soft enemy when no hard target exists; shares capability detection, event registration and settings visibility.
- User runtime acceptance: Classic Era (earlier implementation), Forever, BC Anniversary, MoP Classic and Retail Midnight 12.1.x. Retail 12.2.0 confirmed native acquisition and combat targeting.
- Action Targeting requires Blizzard's SoftTargetEnemy setting to allow the active input method; user verified value 3.

### Retail 12.2.0 recovery
- Restore compatibility and specialization bootstrap and load ordering.
- Restore native health/power bar rendering, alternate mana, CombatFader, VisualHeal and LuaTexts guards; inaccessible numeric text uses existing fallback rather than measured data.
- Restore guarded aura queries, filters, highlights and tooltips; skip inaccessible aura entries. ComboPoints no longer iterates protected event payloads and guards resource and overflow reads.
- Restore reversible HideBlizzard implementation. User verified Edit Mode without errors and frame restoration without reload.
- Restore CombatText secret-value checks and preview-state cleanup; inaccessible amounts are omitted.
- Restore guarded CastBar IDs, icons and timestamps; guard latency cooldown and timing reads. User passed all ten CastBar/latency acceptance checks, including combat soft targeting and no new taint or blocked actions. Restricted casts may be suppressed.

### Packaging and verification
- Compare against the supplied original v4.2.50 distribution. Include differing application sources, packaging configuration and executable verification tests. Consolidate historical reports and stage notes into this changelog; omit duplicate Markdown, text reports, stale JSON reports, vendor directories and obsolete backups. Preserve original baseline library bytes and inventory; explicitly record v4.2.50 as the comparison baseline.
- Add Retail interface support 120107 and 120200, and BC 20506, alongside existing declarations. Preserve packager version tokens and inactive manifests.
- Exact final overlay requires cross-client regression testing; dedicated Aura, LuaTexts, AltManaBar and VisualHeal checks remain outstanding. No upstream PR or Git push performed.

Historical compatibility changes through **compat-20261104.1**, including Stages 01–01AM. Source version fields retain `@project-version@` for the packager.

## compat-20261104.1 — Combat text secret values (2026-11-04)

- Guarded CombatText’s `UNIT_COMBAT` payload before comparing, formatting, or looking up its fields. Readable damage, healing, and energize amounts retain their original presentation. Restricted amounts are omitted, and readable wound flags still show their localized outcomes.
- Guarded group membership and the damage school used for text colors. The Blizzard party-frame health errors require separate in-game taint tracing.

## compat-20261015.1 — Totem sound registration (2026-10-15)

- Replaced the obsolete default totem sound path with FileDataID `567460`, correcting the LibSharedMedia missing-file error during Totems module loading and the default playback path.
- Preserved the existing `Drop` profile value, per-element custom sound choices, sound previews, and silent world-entry updates. An unresolved media lookup falls back to the default file ID.
- Loaded Totems through the private addon namespace. Retained the October 13 status-bar corrections, all packager version tokens, existing secure frame behavior, and all 139 locked library files.
- Passed 147 focused startup, playback, profile, and options checks, plus the 130 existing native-options assertions. Live audio confirmation remains pending; the separate incomplete Edit Mode trace remains undiagnosed.

## compat-20261013.2 — Revised status-bar refactor (2026-10-13)

- Restored exact `@project-version@` placeholders in all application TOCs and the runtime version string, preserving automated release substitution and the existing development-build fallback.
- Moved reputation event dispatch to one unnamed native frame in the private addon namespace. The frame and callback are reused across module toggles; disabling unregisters its events and clears the cached display state.
- Cached one reputation snapshot per event for all player frames. Display queries reuse scalar values, with no new polling script, table creation, or frame creation in this module's update paths.
- Selected modern reputation APIs on Retail with legacy and capability fallbacks for other clients. Handled unavailable faction/renown data, unreadable values, and invalid paragon thresholds safely. Replaced the friendship UI-mixin dependency with private rank-color calculation matching Blizzard's behavior.
- Retained the shared status-bar hook removal, class-resource correction, secure unit frames and headers, saved profiles, and all 139 library files. All 2,198 offline assertions pass; live-client confirmation remains pending.

## compat-20261013.1 — Reputation and status-bar compatibility (2026-10-13)

- Removed the reputation module's secure hooks on Blizzard's shared status-tracking manager and legacy experience-bar updater. Reputation now refreshes from world entry, faction changes, and supported renown events, addressing the PitBull hook boundary implicated in the reported CVar and override-experience-bar errors.
- Deferred reputation reads while leaving or loading the world and refreshed the display when the module is enabled after login. Blizzard status-bar layout updates no longer trigger unrelated PitBull reputation work.
- Restored the watched faction's name in the modern reputation color path, allowing native faction and paragon colors to display correctly.
- Preserved the class-resource parent correction, reversible frame toggles, existing profiles, and all 139 bundled library files. Added regression coverage against the supplied Retail, Forever, BCC, Mists, and Era sources; live-client confirmation of the reported errors remains pending.

## Core and client compatibility

- Added a private compatibility bootstrap and native/legacy API adapters for addon loading and metadata, spells, range and cooldown queries, auras, tooltips, and reputation.
- Added optional restriction-state monitoring and world-entry refreshes. Corrected the API lookup to `C_RestrictedActions.GetAddOnRestrictionState`, with a legacy fallback where available.
- Added explicit Era and Camelot entry points, optional DogTag manifests, client-specific module selections, and manifest diagnostics. Separated Forever/Camelot identity from Classic.
- Corrected Forever's Interface declaration to **16001**. At that stage Retail manifests retained **120100, 120105**; the release candidate above extends those declarations.
- Added default boss-group and focus units to existing TBC profiles inherited from earlier Classic releases in upstream v4.2.49.

## Blizzard frames, Edit Mode, and scenario targets

- Made Hide Blizzard frames settings reversible. Unchecking an option, changing profiles, or disabling the module restores frames immediately outside combat; combat changes apply afterward using the latest settings.
- Preserved Blizzard events, unit watches, contextual visibility, parent requests, party-frame pools, and raid-display preferences. Covered optional frames, delayed addon loading, and generated compact party and arena frames.
- Preserved native cast-bar and alternate-power parenting and methods, avoiding the direct `Show` override that caused Edit Mode taint. Removed obsolete reload instructions and the module's Reload UI option.
- Fixed the Retail Midnight `ClassPowerBar.lua:11` error on 12.1.0 build 69933. Modern class-resource bars now use reversible alpha/mouse suppression while retaining the parent chain needed by Blizzard's unit lookup, combat callbacks, setup, and maximum-power updates. Classic keeps its existing suppression and Mists Monk/Paladin aliases.
- Fixed scenario NPC targets remaining hidden or showing a stale previous unit when their GUID is restricted. Added private per-frame identity revisions, distinguished restricted live units from absent units, and refreshed matching frames and portraits when targets change.

## Health, power, and healing predictions

- Added example values and colors for configuration previews and guarded live reads during restricted startup. CombatFader remains visible when health or power data is inaccessible.
- Repaired shared bar getters, health-fraction scaling, and fill geometry. Preserved readable-value reverse, deficit, fade, animation, and extra-segment behavior while sending inaccessible values through native display methods.
- Preserved health-bar controls through death, ghost, disconnection, resurrection, and reconnection, with visible fallback values and appropriate state colors.
- Improved live unit-event updates and `best_unit` selection for swapped or target-chain frames. Corrected primary/alternate-mana hiding, the HealthBar queue-rename regression, and the duplicated color-options callback that prevented loading.
- Centralized VisualHeal control creation and corrected preview, incoming-heal, absorb, endpoint, and replacement-control handling. Inaccessible prediction data clears the affected overlay until readable data returns.

## Auras and tooltips

- Guarded aura fields, ownership, dispel types, sorting, filters, and highlights against restricted values. Replaced raw source-unit/name comparisons with derived ownership and stable numeric keys.
- Matched aura-tooltip refreshes by instance ID with spell-ID fallback, replacing name-based matching.
- Guarded stack counts, cooldown timing, and icon assignment, with spell-texture or sample-icon fallback when live icons are inaccessible.
- Added display/highlight filter fallback handling and removed reliance on the deprecated aura-consolidation tuple.
- Fixed Classic Era atlas resets and stale texture-cache state. Checked spell availability before aura-filter conversion and deferred saved-name insertion until ID iteration completes.
- Left unit-tooltip title coloring to Blizzard's native unit-tooltip path, avoiding restricted identity checks on compound units such as `targettarget`.

## Casting and text

- Guarded cast timing, interruptibility, identifiers, icon paths, and cached cast data. Restricted Retail casts suppress the cast display without preventing the owning unit frame from updating.
- Moved cast caches and ScriptEnv cast-data lookup to unit-token keys, including target-chain frames. Used token matching for cast-to-frame updates and latency player detection.
- Suppressed unsafe Mainline global-cooldown duration sizing while retaining cast-queue handling.
- Corrected LuaTexts pooled-table cleanup and guarded release of non-table input. Replaced CombatText's live FontString comparison with an internal preview-state flag.
- Kept DogTagTexts optional, corrected standalone library include paths, and modernized load-on-demand handling. Earlier supplied text-provider changes covered restricted compiler results, modern aura scanning, native/legacy cast APIs, and health/ghost-state calculations.

## Unit caches and indicators

- Added access-aware string, GUID, boolean, equality, and table helpers for core frame caches, LuaTexts status/event updates, Highlight, Border, and player/pet power matching.
- Replaced GUID-keyed throttled aura, health, power, and ready-check queues with unit-token keys; corrected queue iteration and avoided queued aura work while leaving the world.
- Used unit-token leader detection and handled ready-check frames represented by a target or `best_unit`.

## Options and specialization profiles

- Added native specialization-profile switching while preserving existing bindings and older alternate-profile data, including deferred changes during combat.
- Added PitBull-owned toggle, multiselect, three-state, and radio controls without replacing shared AceGUI widget types, constructors, or versions.
- Retained saved-profile compatibility and the existing AceConfig/AceGUI options container. Whole-addon dependency removal remains ongoing.

## Library boundary and documentation

- Restored and locked all **139 bundled library files** to the supplied scenario-target baseline. Added SHA-256 inventory and boundary verification; application-only distributions exclude library files.
- Reverted the temporary AceGUI CheckBox, LibDualSpec, and DogTag compiler whitespace-pattern edits in compat-20261010.1.
- Earlier guarded normalization, secure-call, and string-conversion experiments were superseded by later access-aware boundaries and native rendering corrections.
- Consolidated **82 changelog files** into this single document, removing repeated stage/Git copies, redundant explanations, testing prompts, and unrelated-addon notes.

## Historical verification and maintenance

- Classic Era atlas reset and aura spell-availability fixes passed 257 isolated assertions; the earlier Mists optional-frame and alias correction passed 99 focused assertions. These counts refer to their respective earlier builds.
- August 23 scenario and secret-value fixes separated restricted identities from absent units, refreshed portraits, and suppressed inaccessible enemy casting and heal-prediction data. Those fixes are summarized in the module sections above.
- Vendor directories remain read-only; application adapters must not replace shared library functions, constructors or versions, or Blizzard global APIs.
- Current overlay verification: 252 core, 980 HideBlizzard, 130 native-options and 63 specialization-profile assertions (1,425 total). The verifier checks all 138 original v4.2.50 library files byte-for-byte. These are simulated tests, not a certification of the final build in game.
- Run the retained tests from the parent of the addon directories: `texlua PitBull4/Tests/compatibility_regressions.lua`, `texlua PitBull4/Tests/hide_blizzard_regressions.lua`, `texlua PitBull4/Tests/native_options_regressions.lua`, `texlua PitBull4/Tests/spec_profiles_regressions.lua`, and `python3 PitBull4/Tests/verify_library_boundary.py`. The packaging check validates source DogTag relocation and version substitution.

## Earlier status-bar verification (compat-20261013.2)

The revised status-bar hotfix passed **2,198 offline assertions**, including **745 reputation/status-bar checks** and the existing compatibility, frame, options, and profile suites. Both original status-tracking and override-experience event paths ran against all five supplied client sources. Class-resource callbacks also passed against the updated Retail 12.1.5 build 70391 source. Packager-token checks and all **16 root manifest load graphs** pass. Earlier static checks covered **122 application Lua files** and **91 XML files**; these results are historical and not a new live-client certification.

These historical local results do not certify live-client secrecy, taint, secure execution, layout, or performance.

## [v4.2.50](https://github.com/nebularg/PitBull4/tree/v4.2.50) (2026-06-14)
[Full Changelog](https://github.com/nebularg/PitBull4/compare/v4.2.49...v4.2.50) [Previous Releases](https://github.com/nebularg/PitBull4/releases)

- Bump TOCs for 5.5.4  
- LuaTexts: Fix SmartRace for AI units in Classic  
    Resolves #101

