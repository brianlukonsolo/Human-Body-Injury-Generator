# 🩸 Human Body Injury Generator

> A deterministic, dependency-free Lua trauma simulation engine for game agents.

Human Body Injury Generator v3 goes far beyond choosing a random wound. It models
mechanism-driven trauma, protection, bleeding, physiology, deterioration,
treatment, triage, functional impairment, prognosis, reporting, and persistent
event history while preserving the straightforward v2 API.

> [!IMPORTANT]
> This library is designed exclusively for games, stories, training software, and
> fictional simulations. Its coefficients and outcomes are gameplay abstractions,
> not medical predictions. Never use it for diagnosis or real-world treatment.

## ✨ Highlights

- 🎲 Deterministic per-agent random generators for replays, saves, and tests.
- 🧍 Classic 9-part, extended 14-part, and custom anatomy profiles.
- 🩹 241 weighted templates with 211 distinct injury names across 9 regions.
- 💥 11 trauma mechanisms: blunt, penetrating, ballistic, sharp, blast, crush,
  fall, collision, burn, electrical, and chemical.
- 🛡️ Per-body-part protection with mechanism-specific mitigation.
- ❤️ Live simulated vitals, blood loss, consciousness, pain, and function.
- ⏱️ Time-based bleeding, physiological deterioration, and delayed death.
- 🧰 13 treatments with applicability rules and prioritized recommendations.
- 🚦 START-inspired game triage with green, yellow, red, and black categories.
- 🎮 Ready-to-use movement, aim, stamina, perception, and combat modifiers.
- 🔎 Structured queries, prognosis, trauma events, and a filterable timeline.
- 💾 Plain-table snapshots that preserve the complete simulation state.
- 📋 Detailed and compact fixed-width reports for terminals and game consoles.
- ✅ 53 framework-free tests verified across multiple Lua runtimes.

## 🚀 Quick start

```lua
local injuryGenerator = require("lib.humanBodyInjuryGenerator")

local agent = injuryGenerator.getHumanBody({
  profile = "extended",
  seed = 42
})

agent:setProtection("torso", {
  ballistic = 0.7,
  blunt = 0.3
})

agent:applyTrauma({
  mechanism = "ballistic",
  intensity = 0.8,
  count = 3,
  allowFatal = false
})

agent:advanceTime(5, { allowDeath = false })

print(agent:getPrettyMedicalReport("Agent 47", {
  includeIds = true,
  width = 110
}))
```

The library uses only Lua's standard library and supports Lua 5.1-compatible
syntax. Copy the `lib` directory into a project and require the generator module.

## 🧪 Professional examples

Run any example from the repository root:

| Example | Demonstrates |
| --- | --- |
| `example_basic_injury_report.lua` | Seeded generation and reporting. |
| `example_mechanism_driven_trauma.lua` | Collision and protection. |
| `example_treatment_and_stabilization.lua` | Treatment and stabilization. |
| `example_game_agent_integration.lua` | AI state and modifiers. |
| `example_persistence_and_replay.lua` | Save and timeline restoration. |

For example:

```sh
lua example_mechanism_driven_trauma.lua
```

Every example uses a fixed seed so its output is reproducible.

## 🧠 How the engine is organized

The project separates its large data sets from simulation logic:

| Module | Responsibility |
| --- | --- |
| `lib/humanBodyInjuryGenerator.lua` | Core simulation and public API. |
| `lib/humanBodyInjuryCatalog.lua` | Anatomical injury templates. |
| `lib/humanBodyMedicalData.lua` | Gameplay medical data. |

No module changes Lua's global random state. Each body owns an independent random
generator unless a custom source is supplied.

## 🧍 Anatomy profiles

The default `classic` profile retains the original nine parts:

```lua
local body = injuryGenerator.getHumanBody()
```

The `extended` profile adds hands, feet, and the pelvis:

```lua
local body = injuryGenerator.getHumanBody({ profile = "extended" })
```

An agent can use any ordered subset of supported parts:

```lua
local creature = injuryGenerator.getHumanBody({
  bodyParts = { "head", "torso", "leftLeg", "rightLeg" }
})
```

### Construction options

| Option | Description |
| --- | --- |
| `profile` | `"classic"` by default or `"extended"`. |
| `bodyParts` | Custom ordered array of supported body-part names. |
| `injuryChance` | Default per-part generation probability from `0` to `1`. |
| `seed` | Numeric seed owned by this body. |
| `rng` | Custom random function or object with a `random` method. |
| `physiology` | Optional baseline vital values and blood volume. |
| `onInjury` | Called when an injury is recorded. |
| `onDeath` | Called when the subject changes from alive to dead. |
| `onHeal` | Called when an injury is removed. |
| `onTrauma` | Called after a mechanism-driven trauma event. |
| `onTreatment` | Called after a treatment is applied successfully. |
| `onProgress` | Called after simulated time advances. |

## 🎯 Injury generation

The familiar whole-body and targeted workflows remain available:

```lua
local records, anyFatal = body:causeInjuries({
  injuryChance = 0.4,
  maxInjuries = 3,
  severity = { "moderate", "severe" },
  allowFatal = false
})

local fracture = body:causeInjury("leftArm", {
  name = "radial fracture"
})
```

Generate without recording or changing body state:

```lua
local candidate = injuryGenerator.generateInjury("head", {
  severity = "critical",
  rng = injuryGenerator.newRandom(42)
})

local another = body.body.leftArm:injure({ severity = "minor" })
```

### Generation options

| Option | Description |
| --- | --- |
| `bodyParts` | Ordered subset considered by `causeInjuries`. |
| `injuryChance` | Per-part probability from `0` to `1`. |
| `maxInjuries` | Maximum records generated by one call. |
| `severity` | Severity string, array, or lookup table filter. |
| `name` | Exact catalog injury name. |
| `mechanism` | Restricts selection to injuries compatible with a mechanism. |
| `allowFatal` | Set to `false` to suppress fatal resolution. |
| `stopOnFatal` | Stops whole-body generation after the first fatal result. |
| `allowAfterDeath` | Allows records to be added to a dead body. |
| `rng` | Per-operation random-source override. |
| `catalog` | Custom weighted template array for this operation. |

Every generated record includes the original compatibility flags plus richer data:

```lua
record.id
record.name
record.bodyPart
record.region
record.severity
record.category
record.mechanism
record.isFatal
record.isBleeding
record.isShellshocked
record.isShellShocked -- compatibility alias
record.isInPain
record.painScore
record.bleedingRate
record.bleedingType
record.bleedingControl
record.functionLoss
record.consciousnessImpact
record.respiratoryImpact
record.airwayRisk
record.infectionRisk
record.recoveryMinutes
record.elapsedMinutes
record.isStabilized
record.treatments
```

## 💥 Mechanism-driven trauma

`applyTrauma` creates a coherent event rather than independently checking every
body part:

```lua
local event = body:applyTrauma({
  mechanism = "blast",
  intensity = 0.75,
  count = 5,
  bodyParts = { "head", "torso", "leftArm", "rightArm" },
  allowFatal = false
})
```

Intensity ranges from `0` to `1`. It influences severity while the mechanism
changes anatomical and injury-category weights. The returned event contains its
stable ID, time, mechanism, requested count, recorded injuries, and prevented
impacts.

Supported mechanism IDs are:

```text
blunt  penetrating  ballistic  sharp  blast  crush
fall   collision    burn       electrical  chemical
```

Inspect their labels, descriptions, and weighting data programmatically:

```lua
local mechanisms = injuryGenerator.getTraumaMechanisms()
```

## 🛡️ Protection and armor

Protection is a mitigation ratio from `0` to `1` for a body part:

```lua
body:setProtection("head", {
  all = 0.1,
  blunt = 0.6,
  ballistic = 0.8
})

local helmet = body:getProtection("head")
```

The greater of `all` and the exact mechanism value is applied. Very low effective
intensity prevents an impact entirely; otherwise the reduced intensity influences
the generated severity. Protection state is included in snapshots.

## ❤️ Physiology and deterioration

Each agent tracks baseline and current gameplay physiology:

- blood volume, accumulated loss, deficit, and active bleeding rate;
- heart rate and systolic/diastolic pressure;
- respiratory rate and oxygen saturation;
- temperature, pain score, shock index, and condition status;
- AVPU-style consciousness: `alert`, `voice`, `pain`, or `unresponsive`.

```lua
local vitals = body:getPhysiology()
print(vitals.heartRate)
print(vitals.systolicPressure, vitals.diastolicPressure)
print(vitals.oxygenSaturation)
print(vitals.bloodLossPercent)
```

Advance the simulation in minutes:

```lua
local progress = body:advanceTime(10, {
  allowDeath = true
})

print(progress.bloodLossMl, progress.died)
```

Active wounds lose blood according to their rate and treatment control. The engine
then recalculates vitals, consciousness, function, and condition. At extreme
gameplay thresholds, untreated physiological deterioration can become fatal.

Baseline values can be customized for different species or agent classes:

```lua
local body = injuryGenerator.getHumanBody({
  physiology = {
    bloodVolumeMl = 6200,
    heartRate = 58,
    systolicPressure = 125,
    diastolicPressure = 78,
    respiratoryRate = 14,
    oxygenSaturation = 99,
    temperatureC = 37
  }
})
```

## 🧰 Treatment and stabilization

Injury treatments require a target injury ID, body part, or predicate:

```lua
body:applyTreatment("tourniquet", injury.id)
body:applyTreatment("splint", "leftArm")
body:applyTreatment("burn_dressing", function(candidate)
  return candidate.category == "burn"
end)
```

Subject-level support takes no target:

```lua
body:applyTreatment("oxygen")
body:applyTreatment("airway_positioning")
body:applyTreatment("analgesia")
body:applyTreatment("iv_fluids", nil, { amount = 750 })
```

| Treatment ID | Scope | Gameplay effect |
| --- | --- | --- |
| `direct_pressure` | Injury | Reduces suitable external bleeding. |
| `pressure_bandage` | Injury | Sustains external hemorrhage control. |
| `wound_packing` | Injury | Strong control for a deep external wound. |
| `tourniquet` | Injury | Near-total control of extremity bleeding. |
| `surgical_control` | Injury | Controls simulated internal bleeding. |
| `splint` | Injury | Improves musculoskeletal function. |
| `chest_seal` | Injury | Reduces penetrating chest impact. |
| `burn_dressing` | Injury | Reduces burn pain and infection risk. |
| `decontamination` | Injury | Reduces simulated chemical-exposure effects. |
| `airway_positioning` | Subject | Provides airway and oxygen support. |
| `oxygen` | Subject | Raises simulated oxygen saturation. |
| `analgesia` | Subject | Reduces total simulated pain. |
| `iv_fluids` | Subject | Temporarily supports circulating volume. |

The engine rejects or reports non-applicable treatment attempts without changing
the injury. Ask it for ordered, structured recommendations:

```lua
for _, recommendation in ipairs(body:getTreatmentRecommendations()) do
  print(
    recommendation.priority,
    recommendation.treatment,
    recommendation.injuryId,
    recommendation.reason
  )
end
```

## 🚦 Triage, function, and game-agent effects

The triage result is structured for decision systems:

```lua
local triage = body:getTriageAssessment()
print(triage.category, triage.color, triage.priority)
print(triage.canWalk, triage.isBreathing)
print(triage.hasPerfusion, triage.followsCommands)
```

| Category | Color | Simulation meaning |
| --- | --- | --- |
| `minor` | Green | Walking and passes immediate checks. |
| `delayed` | Yellow | Injured without immediate red criteria. |
| `immediate` | Red | Respiratory, perfusion, or command-following concern. |
| `expectant` | Black | Not breathing in the simulated assessment. |
| `deceased` | Black | Agent is already marked dead. |

Functional state is available directly:

```lua
local functionState = body:getFunctionalStatus()
print(functionState.mobility, functionState.dexterity, functionState.overall)
print(functionState.canWalk, functionState.canUseBothHands)
```

Or use game-ready multipliers:

```lua
local effects = body:getGameplayEffects()

agent.speed = agent.baseSpeed * effects.movementSpeedMultiplier
agent.aim = agent.baseAim * effects.aimStabilityMultiplier
agent.stamina = agent.baseStamina * effects.staminaMultiplier

if not effects.canFight then
  agent.state = "withdraw"
end
```

## 🔎 Queries and prognosis

Find a stable record by ID or filter the body without exposing internal tables:

```lua
local injury = body:getInjuryById(3)

local urgentBleeding = body:findInjuries({
  severity = { "severe", "critical" },
  isBleeding = true,
  isStabilized = false
})
```

Supported filters are `bodyPart`, `severity`, `category`, `mechanism`, `isBleeding`,
`isFatal`, and `isStabilized`.

`getPrognosis()` summarizes the current trend, triage category, longest recovery
estimate, need for advanced care, and active bleeding, respiratory, or neurological
threats:

```lua
local prognosis = body:getPrognosis()
print(prognosis.status, prognosis.trend)
print(prognosis.estimatedRecoveryMinutes)
```

## 🧩 Custom injuries and catalogs

Apply a game-specific injury without editing the built-in catalog:

```lua
local injury = body:applyInjury("leftHand", {
  name = "arcane plasma burn",
  severity = "severe",
  category = "burn",
  mechanism = "arcane",
  isFatal = false,
  isBleeding = false,
  isShellshocked = true,
  isInPain = true,
  painScore = 8,
  functionLoss = 0.6,
  infectionRisk = 0.2,
  recoveryMinutes = 14400,
  metadata = {
    damageType = "magic",
    sourceEntityId = 912
  }
})
```

Only `name` is required. Missing rich values are inferred from severity and name,
which also makes v2 custom-injury code compatible.

A custom generation catalog uses `name`, `severity`, and `weight`. The `fatal`,
`bleeding`, `shellshocked`, and `pain` values may be Booleans or probabilities:

```lua
local customCatalog = {
  {
    name = "energy blast",
    severity = "critical",
    weight = 1,
    fatal = 0.2,
    bleeding = false,
    shellshocked = 0.8,
    pain = true,
    category = "energy",
    respiratoryImpact = 0.3
  }
}
```

## 📋 Reports and summaries

The detailed report contains identity, life state, triage, totals, simulated vitals,
function, an aligned injury table, and a narrative assessment:

```lua
print(body:getPrettyMedicalReport("Lt. John Doe", {
  width = 100,
  includeIds = true,
  includeEmptyParts = false,
  includeSeverity = true,
  includePhysiology = true,
  groupDuplicates = true
}))
```

Widths from 72 to 160 are supported. Output uses plain ASCII borders for reliable
alignment in Windows terminals, IDE consoles, logs, and embedded engines.

Use the compact layout for smaller consoles:

```lua
print(body:generateMedicalReport({
  layout = "compact",
  width = 80
}))
```

Programmatic systems should consume `getSummary()` instead of parsing text:

```lua
local summary = body:getSummary()
print(summary.totalInjuries)
print(summary.bySeverity.critical or 0)
print(summary.byCategory.fracture or 0)
print(summary.activeBleedingRate)
print(summary.functionalStatus.mobility)
```

## 🕒 Trauma events and timeline

The engine records injuries, trauma events, protection changes, treatments, time
progression, healing, revival, and death:

```lua
local allHistory = body:getHistory()
local treatments = body:getHistory({ type = "treatment" })
local latest = body:getHistory({ limit = 10 })
local traumaEvents = body:getTraumaEvents()
```

Each entry includes a stable event ID, simulation time, type, and structured
details. This is useful for combat logs, replays, analytics, and AI memory.

## 💾 Saving and restoring

`toTable()` returns plain Lua data suitable for the serializer chosen by the host
game:

```lua
local snapshot = body:toTable()
local restored = injuryGenerator.restoreHumanBody(snapshot)
```

The snapshot preserves anatomy, life state, injuries, IDs, advanced attributes,
simulation clock, physiology, support, protection, trauma events, history, and the
owned random-generator state. Restoration does not replay callbacks.

Version 2 snapshots remain loadable; missing advanced fields receive v3 defaults.

## ❤️‍🩹 Healing and lifecycle

```lua
body:healInjury("leftArm", injury.id)
body:healInjury("leftArm", "scratch", true)

body:clearInjuries("leftLeg") -- omit the part to clear the whole body
body:revive(true)              -- optionally remove fatal records
body:reset()                   -- clean injuries and simulation progress
```

Healing a fatal record does not implicitly revive the agent. Life-state changes
remain explicit so the host game's rules stay in control.

Callbacks connect the model to an event bus, ECS, behavior tree, or quest system:

```lua
local body = injuryGenerator.getHumanBody({
  onInjury = function(subject, record) end,
  onDeath = function(subject, fatalRecord) end,
  onHeal = function(subject, removedRecord) end,
  onTrauma = function(subject, event) end,
  onTreatment = function(subject, result) end,
  onProgress = function(subject, progress) end
})
```

Callback payloads are defensive copies.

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
- `getCatalogStats()`
- `getTraumaMechanisms()`
- `getTreatmentCatalog()`
- `generateInjury(bodyPartOrRegion, options)`
- `getRandomHeadInjury`, `getRandomNeckInjury`, `getRandomShoulderInjury`
- `getRandomArmInjury`, `getRandomHandInjury`, `getRandomTorsoInjury`
- `getRandomPelvisInjury`, `getRandomLegInjury`, `getRandomFootInjury`

### Body methods

- `causeInjury(bodyPart, options)`
- `causeInjuries(options)`
- `applyInjury(bodyPart, injury, options)`
- `applyTrauma(options)`
- `setProtection(bodyPart, protection)`
- `getProtection(bodyPart)`
- `applyTreatment(treatmentId, target, options)`
- `getTreatmentRecommendations()`
- `advanceTime(minutes, options)`
- `getPhysiology()`
- `getFunctionalStatus()`
- `getGameplayEffects()`
- `getTriageAssessment()`
- `getPrognosis()`
- `getInjuries(bodyPart)`
- `getInjuryById(id)`
- `findInjuries(filter)`
- `getTraumaEvents()`
- `getHistory(options)`
- `healInjury(bodyPart, selector, healAllMatches)`
- `clearInjuries(bodyPart)`
- `revive(removeFatalInjuries)`
- `reset()`
- `getSummary()`
- `toTable()`
- `setCallbacks(callbacks)`
- `generateMedicalReport(options)`
- `getPrettyMedicalReport(subject, options)`

Both the original dot style and conventional colon style are accepted by body
methods. Existing calls such as `body.causeInjuries()` remain valid.

## ✅ Tests and formatting

Run the dependency-free test suite:

```sh
lua tests/run.lua
```

If Node.js is available, Fengari provides another compatibility check:

```sh
npx --yes --package fengari-node-cli fengari tests/run.lua
```

Check formatting with StyLua:

```sh
npx --yes @johnnymorganz/stylua-bin --check \
  lib/humanBodyInjuryCatalog.lua \
  lib/humanBodyInjuryGenerator.lua \
  lib/humanBodyMedicalData.lua \
  tests/run.lua \
  example_*.lua
```

The suite currently contains 53 tests and retains coverage for the complete v2
surface alongside the new v3 systems.

## 📚 Simulation design references

The game-facing concepts and terminology were informed by authoritative public
emergency-care material, while all numeric injury effects remain deliberately
fictional and gameplay-calibrated:

- [WHO Basic Emergency Care](https://www.who.int/teams/integrated-health-services/clinical-services-and-systems/emergency-and-critical-care/bec)
  informed the systematic breathing, circulation, and mental-status model.
- [WHO Interagency Integrated Triage Tool](https://www.who.int/tools/triage)
  informed the use of red, yellow, and green urgency categories.
- [HHS CHEMM START adult triage](https://chemm.hhs.gov/startalgotext.htm)
  informed the walking, breathing, perfusion, and command-following checks.
- [MedlinePlus vital signs](https://medlineplus.gov/ency/article/002341.htm)
  informed the default healthy-adult baseline ranges.
- [American College of Surgeons Stop the Bleed](https://www.stopthebleed.org/about/faq/)
  informed the distinction between pressure, packing, and tourniquet gameplay
  actions.
- [WHO Guidelines for Essential Trauma Care](https://www.who.int/publications/i/item/guidelines-for-essential-trauma-care)
  informed the library's emphasis on airway, breathing, shock, hemorrhage control,
  and structured reassessment.

These sources do not validate this library as a clinical tool. The implementation
intentionally favors predictable, configurable game behavior over medical
fidelity.

## 🔄 Upgrading from v2

Most v2 code requires no changes:

- all former module functions and body methods remain;
- classic and extended body-part names are unchanged;
- original injury names remain in the catalog;
- all original Boolean fields remain on injury records;
- dot-style and colon-style calls both remain supported;
- old snapshots and minimal custom injuries are enriched automatically.

The main visible change is that reports include triage and physiology by default.
Set `includePhysiology = false` when the former compact information density is
preferred.
