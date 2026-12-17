# 📜 Changelog

All notable changes to Human Body Injury Generator are recorded here.

## 🩹 3.1.0

A bug-fix release for the v3 trauma engine. The public API is unchanged; new
options are additive.

### 🐛 Fixed

- 🩹 **Stabilization could be undone.** Applying direct pressure after a splint set
  `isStabilized` back to `false`. Stabilization is now kept once reached.
- 💾 **Snapshots lost treatment effects.** `toTable()` and `restoreHumanBody()`
  dropped `painRelief`, `respiratoryRecovery`, `airwayRecovery`,
  `traumaIntensity`, and `protectionMitigation`, so restored vitals got worse.
  Restored bodies now report the same vitals as the original.
- 🪦 **Dead bodies looked alive.** A deceased subject reported normal vitals,
  `canWalk = true`, `followsCommands = true`, and a movement multiplier above
  `0`. Vitals, function, and gameplay multipliers are now `0`, dead bodies stop
  losing blood, recommendations are empty, and treatment needs
  `allowAfterDeath = true`.
- 🩸 **Every wound bled forever.** An untreated minor cut was fatal after about
  two days. Minor and moderate bleeding now clots on a per-type half-life, and
  `hemostasisHalfLifeMinutes` overrides it for one injury.
- 🧰 **Treatments stacked without limit.** Five splints restored a fractured leg
  completely. Each injury treatment now takes effect once per injury and later
  attempts return `"already applied"`.
- ⏳ **Support never wore off.** Oxygen, airway positioning, and analgesia now
  last 60, 30, and 240 minutes, and IV fluids halve every 90 minutes.
- 🔢 **Reports differed between Lua versions.** Lua 5.3 and newer printed
  `HR: 72.0 bpm`. Reports now print the same numbers on every runtime.
- 🕒 **History grew without bound and limited queries were slow.** History now
  keeps the newest 1,000 entries by default, and `getHistory({ limit = n })` reads
  only the newest entries.
- 🚦 **Expectant triage was unreachable.** Respiratory rate could never reach `0`.
  A blocked airway or overwhelming respiratory injury now stops breathing, which
  is fatal after 4 minutes without airway care.
- 🧪 **Decontamination disappeared after a burn dressing.** Recommendations now
  track which treatments were given instead of relying on `isStabilized`.
- 🎯 **Some recommendations could not be applied.** Bleeding flagged with a rate
  of `0` no longer produces bleeding-control advice, and bleeding advice now
  escalates instead of repeating the same treatment.
- 🎗️ **Tourniquets applied to shoulders.** They now apply to arms, hands, legs,
  and feet; severe shoulder bleeding is treated as junctional.
- 💢 **The tourniquet pain setting was ignored.** A tourniquet now adds one point of
  pain, as its data always specified.
- 🎲 **NaN was accepted as a probability or seed.** NaN and infinite values are now
  rejected.

### ✨ Added

- `historyLimit` construction option, saved in snapshots.
- `durationMinutes` option for oxygen, airway positioning, and analgesia.
- `hemostasisHalfLifeMinutes` field for templates and custom injuries.
- `hemostasis` timeline events and `progress.bleedingStopped`.
- `physiology.respiratoryArrest` and `physiology.apneaMinutes`.
- `"volume support limit reached"` and `"subject is dead"` treatment reasons.
- 🎨 Project logo and section artwork in `assets/`.
- 🎬 Vehicle Unit Alpha demo: an animated GIF, an offline interactive replay,
  and `example_collision_replay.lua`.
- ✅ 19 regression tests, for 72 in total.

## 💥 3.0.0

- Evolved the injury generator into a mechanism-driven trauma engine with
  protection, physiology, treatment, triage, prognosis, timeline, and snapshots.

## 🧱 2.0.0

- Overhauled the injury simulation library with profiles, a larger catalog,
  deterministic random generators, and reports.
