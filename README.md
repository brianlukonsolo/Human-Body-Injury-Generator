# 🩺 Human Body Injury Generator

> A dependency-free Lua library for generating, recording, healing, reporting, and
> restoring injuries on game agents.

Human Body Injury Generator v2 provides deterministic simulation, weighted trauma
selection, configurable anatomy, custom injuries, lifecycle callbacks, persistent
state, and polished console medical reports—using only the Lua standard library.

> [!IMPORTANT]
> Simulation priorities and injury data are designed for games and fictional
> simulations. They are not intended for real-world medical diagnosis or treatment.

## ✨ Highlights

- 🎲 Reproducible per-body random generators with optional seeds.
- 🧍 Classic 9-part and extended 14-part body profiles.
- 🩹 99 weighted injury templates across 9 anatomical regions.
- 📊 Four severity levels: `minor`, `moderate`, `severe`, and `critical`.
- 🎯 Whole-body, targeted, generated-only, and custom injury workflows.
- ❤️‍🩹 Healing, clearing, revival, reset, and lifecycle callbacks.
- 💾 Plain-table snapshots with stable injury IDs for saving and restoration.
- 📋 Detailed and compact medical reports with deterministic anatomical ordering.
- ✅ Framework-free tests verified on Lua 5.1, Lua 5.4, and Fengari.

## 🚀 Quick start

```lua
local injuryGenerator = require("lib.humanBodyInjuryGenerator")

local body = injuryGenerator.getHumanBody({
  profile = "extended",
  injuryChance = 0.2
})

body:causeInjuries({ maxInjuries = 4 })

print(body:getPrettyMedicalReport("Lt. John Doe", {
  includeIds = true,
  width = 100
}))
```

Run the included example from the project root:

```sh
lua exampleUsage.lua
```

The seed is optional. Supplying one makes results reproducible for saved games,
replays, simulations, and automated tests:

```lua
local body = injuryGenerator.getHumanBody({ seed = 12345 })
```

## 🧍 Body profiles

The default `classic` profile preserves the original nine body parts:

```lua
local body = injuryGenerator.getHumanBody()
```

The `extended` profile adds hands, feet, and pelvis for fourteen parts in total:

```lua
local body = injuryGenerator.getHumanBody({ profile = "extended" })
```

Purpose-specific bodies can use any ordered subset of supported parts:

```lua
local creature = injuryGenerator.getHumanBody({
  bodyParts = { "head", "torso", "leftLeg", "rightLeg" }
})
```

### Body construction options

| Option | Description |
| --- | --- |
| `profile` | `"classic"` (default) or `"extended"`. |
| `bodyParts` | Custom ordered array of supported body-part names. |
| `injuryChance` | Default per-part injury probability; defaults to `0.25`. |
| `seed` | Reproducible numeric seed for this body. |
| `rng` | Custom random function or object with a `random` method. |
| `onInjury` | Callback invoked after an injury is recorded. |
| `onDeath` | Callback invoked on the transition from alive to dead. |
| `onHeal` | Callback invoked when an injury is healed or cleared. |

## 🎯 Generating injuries

Generate injuries across the configured body:

```lua
local records, anyFatal = body:causeInjuries({
  injuryChance = 0.4,
  maxInjuries = 3,
  severity = { "moderate", "severe" },
  allowFatal = false
})
```

Target one body part and optionally require an exact catalog entry:

```lua
local injury = body:causeInjury("leftArm", {
  name = "broken bone"
})
```

Generate without recording or changing body state:

```lua
local injury = injuryGenerator.generateInjury("head", {
  severity = "critical",
  rng = injuryGenerator.newRandom(42)
})

local another = body.body.leftArm:injure({ severity = "minor" })
```

### Generation options

| Option | Description |
| --- | --- |
| `bodyParts` | Ordered subset of body parts to consider. |
| `injuryChance` | Per-part probability from `0` to `1`. |
| `maxInjuries` | Maximum number of records produced by the call. |
| `severity` | Severity string, array, or lookup table used as a filter. |
| `name` | Exact injury name; most useful with a single body part. |
| `allowFatal` | Set to `false` to suppress fatal resolutions. |
| `stopOnFatal` | Stop after the first fatal injury. |
| `allowAfterDeath` | Permit recording on a body already marked dead. |
| `rng` | Override the body's random source for this operation. |
| `catalog` | Custom array of weighted templates for this operation. |

Minor injuries receive higher default weights than rare critical injuries. Only
the selected template has its probabilistic attributes resolved, keeping
generation efficient and avoiding correlated unused outcomes.

## 🧩 Custom injuries and catalogs

Game-specific injuries can be applied without modifying the built-in catalog:

```lua
body:applyInjury("leftHand", {
  name = "arcane burn",
  severity = "severe",
  isFatal = false,
  isBleeding = false,
  isShellshocked = true,
  isInPain = true,
  metadata = {
    damageType = "magic",
    source = "fireball"
  }
})
```

Each recorded injury receives a stable numeric `id`, plus its `bodyPart`, `region`,
`source`, and these concrete Boolean fields:

- `isFatal`
- `isBleeding`
- `isShellshocked`
- `isShellShocked` (compatibility alias)
- `isInPain`

A custom generation template uses `name`, `severity`, and `weight`. Its `fatal`,
`bleeding`, `shellshocked`, and `pain` attributes may be Booleans or probabilities
from `0` to `1`:

```lua
local customCatalog = {
  {
    name = "energy blast",
    severity = "critical",
    weight = 1,
    fatal = 0.25,
    bleeding = false,
    shellshocked = 0.8,
    pain = true
  }
}
```

## ❤️‍🩹 Healing and lifecycle

```lua
local removedById = body:healInjury("leftArm", injury.id)
local removedByName = body:healInjury("leftArm", "scratch", true)

body:clearInjuries("leftLeg") -- omit the part to clear the whole body
body:revive(true)              -- revive and remove fatal injury records
body:reset()                   -- restore a clean, living body
```

Healing a fatal record does not implicitly revive the subject. Life-state changes
remain explicit; call `revive()` when the game rules permit it.

Lifecycle callbacks connect the model to game events:

```lua
local body = injuryGenerator.getHumanBody({
  onInjury = function(subject, record) end,
  onDeath = function(subject, fatalRecord) end,
  onHeal = function(subject, removedRecord) end
})
```

Callbacks receive defensive copies of injury records.

## 📋 Reports and summaries

`getPrettyMedicalReport` produces a detailed fixed-width assessment containing:

- 👤 Subject, life status, profile, and simulation priority.
- 📈 Clinical totals for bleeding, pain, shell shock, and fatal injuries.
- 🧾 An aligned injury table with optional IDs and severity.
- 📝 A narrative assessment generated from the stored records.

```lua
print(body:getPrettyMedicalReport("Lt. John Doe", {
  width = 100,
  includeIds = true,
  includeEmptyParts = false,
  includeSeverity = true,
  groupDuplicates = true
}))
```

The default width is 100 characters and may be configured from 72 to 160. Reports
use plain ASCII so borders and columns remain reliable in Windows terminals, IDE
consoles, log files, and embedded game-engine consoles.

Use the compact layout for logs or smaller consoles:

```lua
print(body:generateMedicalReport({
  layout = "compact",
  width = 80
}))
```

`generateMedicalReport` defaults to `compact`; it also accepts `layout = "detailed"`
and an optional `subject`. `getPrettyMedicalReport` defaults to `detailed` and accepts
`layout = "compact"` when a named compact report is preferred.

### Simulation priorities

| Priority | Meaning |
| --- | --- |
| `CLEAR` | No injuries or adverse indicators. |
| `MINOR` | Minor injuries only. |
| `ATTENTION` | Moderate or painful injuries. |
| `URGENT` | Severe, bleeding, or shell-shocked injuries. |
| `CRITICAL` | Critical or fatal injury records. |
| `DECEASED` | The body is marked dead. |

For programmatic decisions, use the structured summary rather than parsing a report:

```lua
local summary = body:getSummary()
print(summary.totalInjuries, summary.bleeding, summary.fatal)
```

Reports follow deterministic anatomical order. Duplicate grouping compares exact
names and attributes, so names such as `deep cut` and `severe deep cut` cannot hide
one another.

## 💾 Saving and restoring

`toTable()` returns plain Lua data suitable for the serializer selected by the host
game:

```lua
local snapshot = body:toTable()
local restored = injuryGenerator.restoreHumanBody(snapshot, { seed = 12345 })
```

Profiles, body parts, life state, causes of death, injury attributes, metadata,
and injury IDs are preserved. Restoration does not replay historical lifecycle
callbacks.

## 🧰 API reference

### Module functions

- `getHumanBody(options)`
- `restoreHumanBody(snapshot, options)`
- `newRandom(seed)`
- `seedRandomGenerator(seed)`
- `randomBoolean(chance, rng)`
- `generateRandomTrueOrFalse(unlikelihood, rng)`
- `getBodyParts(profile)`
- `getInjuryCatalog(bodyPartOrRegion)`
- `generateInjury(bodyPartOrRegion, options)`
- `getRandomHeadInjury`, `getRandomNeckInjury`, `getRandomShoulderInjury`
- `getRandomArmInjury`, `getRandomHandInjury`, `getRandomTorsoInjury`
- `getRandomPelvisInjury`, `getRandomLegInjury`, `getRandomFootInjury`

### Body methods

- `causeInjury(bodyPart, options)`
- `causeInjuries(options)`
- `applyInjury(bodyPart, injury, options)`
- `getInjuries(bodyPart)`
- `healInjury(bodyPart, selector, healAllMatches)`
- `clearInjuries(bodyPart)`
- `revive(removeFatalInjuries)`
- `reset()`
- `getSummary()`
- `toTable()`
- `setCallbacks(callbacks)`
- `generateMedicalReport(options)`
- `getPrettyMedicalReport(subject, options)`

Both the original dot style and conventional Lua colon style are accepted by body
methods. Existing code such as `body.causeInjuries()` therefore remains valid.

## ✅ Tests and formatting

The test suite has no framework dependency:

```sh
lua tests/run.lua
```

If Lua is unavailable but Node.js is installed, run it through Fengari:

```sh
npx --yes --package fengari-node-cli fengari tests/run.lua
```

Check Lua formatting with StyLua:

```sh
npx --yes @johnnymorganz/stylua-bin --check \
  lib/humanBodyInjuryCatalog.lua \
  lib/humanBodyInjuryGenerator.lua \
  tests/run.lua \
  exampleUsage.lua
```

The code uses Lua 5.1-compatible syntax and standard-library facilities only.
