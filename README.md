<p align="center">
  <img src="assets/logo.webp" alt="Human Body Injury Generator: deterministic Lua trauma engine for game agents" width="860">
</p>

<p align="center">🌐 <strong><a href="https://brianlukonsolo.github.io/Human-Body-Injury-Generator/">Open the live project page →</a></strong></p>

<p align="center">
  <img src="https://img.shields.io/badge/version-3.1.0-F00E0E" alt="Version 3.1.0">
  <img src="https://img.shields.io/badge/Lua-5.1%2B-2C2D72?logo=lua&logoColor=white" alt="Lua 5.1 or newer">
  <img src="https://img.shields.io/badge/dependencies-none-22C55E" alt="No dependencies">
  <img src="https://img.shields.io/badge/tests-72%20passing-22C55E" alt="72 tests passing">
</p>

<p align="center">
  <b>🩸 A deterministic, dependency-free Lua trauma simulation engine for game agents.</b>
</p>

Human Body Injury Generator goes far beyond choosing a random wound. It models
mechanism-driven trauma, protection, bleeding and clotting, physiology,
deterioration, treatment, triage, functional impairment, prognosis, reporting, and
persistent event history, while keeping the straightforward v2 API.

> [!IMPORTANT]
> ⚠️ This library is designed only for games, stories, training software, and
> fictional simulations. Its coefficients and outcomes are gameplay abstractions,
> not medical predictions. Never use it for diagnosis or real-world treatment.

<!-- project-demo:start -->
## 🎬 30-second recorded demo


<!-- source-stats:start -->
📏 **5,623 source lines of code** · **Languages:** Lua.

<details>
<summary>Exact source lines by language</summary>

| Language | Source lines |
| --- | ---: |
| Lua | 5,623 |
| **Total** | **5,623** |

</details>

<sub>First-party source + tests; scc 4.1.0; excludes blank/comment, vendor, generated, docs and data Counted 18 Dec 2026.</sub>
<!-- source-stats:end -->

<p align="center"><img src="docs/site/demo.gif" width="840" alt="Human Body Injury Generator — 30-second recorded demonstration"></p>

30-second browser replay of recorded fictional gameplay states. The controls replay documented scenario values; Lua is not executed.
<!-- project-demo:end -->

## 🎬 Demo: Vehicle Unit Alpha

<p align="center">
  <img src="assets/demo/collision-preview.gif" alt="A seeded vehicle collision reduces a game agent's movement, aim and stamina, and treatment restores walking." width="816">
</p>

A seeded vehicle collision leaves a game agent unable to walk. Ten game minutes
later, a splint and a pressure bandage bring walking back, but the agent still
cannot sprint.

| Stage | Minute | Movement | Aim | Stamina | Walk | Sprint | Triage |
| --- | ---: | ---: | ---: | ---: | :---: | :---: | --- |
| 🟢 Baseline | 0 | 1.00× | 1.00× | 0.98× | ✅ | ✅ | Minor |
| 💥 Impact | 0 | 0.41× | 0.89× | 0.58× | ❌ | ❌ | Delayed |
| ⏱️ Elapsed | 10 | 0.41× | 0.89× | 0.57× | ❌ | ❌ | Delayed |
| 🩹 Treated | 10 | 0.59× | 0.91× | 0.65× | ✅ | ❌ | Minor |
| 💾 Restored | 10 | 0.59× | 0.91× | 0.65× | ✅ | ❌ | Minor |

- 🕹️ [Download the interactive replay](assets/demo/collision-replay.html) and open
  it in a browser. It works offline: pick any of the five stages, use the arrow
  keys, or press Play.
- 🧾 Reproduce every number with
  [`example_collision_replay.lua`](example_collision_replay.lua).

> [!NOTE]
> 🎞️ The animation and replay were recorded with version 3.0.0. In 3.1 the head
> contusion clots, so blood loss after ten minutes is 46 mL rather than 60 mL, and
> treated stamina is 0.65× rather than 0.64×. A restored agent now also matches
> the treated agent exactly, which the replay notes as a 3.0 limitation. The X-rays
> are illustrative artwork, and every figure is a fictional gameplay value.

## 📑 Contents

- [✨ Highlights](#-highlights)
- [🆕 What's new in 3.1](#-whats-new-in-31)
- [🚀 Quick start](#-quick-start)
- [🧪 Examples](#-examples)
- [🧠 How the engine is organized](#-how-the-engine-is-organized)
- [🧍 Anatomy profiles](#-anatomy-profiles)
- [🎯 Injury generation](#-injury-generation)
- [💥 Mechanism-driven trauma](#-mechanism-driven-trauma)
- [🦺 Protection and armor](#-protection-and-armor)
- [💓 Physiology and deterioration](#-physiology-and-deterioration)
- [🧰 Treatment and stabilization](#-treatment-and-stabilization)
- [🚦 Triage, function, and game-agent effects](#-triage-function-and-game-agent-effects)
- [🔎 Queries and prognosis](#-queries-and-prognosis)
- [🧩 Custom injuries and catalogs](#-custom-injuries-and-catalogs)
- [📋 Reports and summaries](#-reports-and-summaries)
- [🕒 Trauma events and timeline](#-trauma-events-and-timeline)
- [💾 Saving and restoring](#-saving-and-restoring)
- [💚 Healing and lifecycle](#-healing-and-lifecycle)
- [📖 API reference](#-api-reference)
- [✅ Tests and formatting](#-tests-and-formatting)
- [📚 Simulation design references](#-simulation-design-references)
- [🔄 Upgrading](#-upgrading)

## ✨ Highlights

- 🎲 Deterministic per-agent random generators for replays, saves, and tests.
- 🧍 Classic 9-part, extended 14-part, and custom anatomy profiles.
- 🩹 241 weighted templates with 211 distinct injury names across 9 regions.
- 💥 11 trauma mechanisms: blunt, penetrating, ballistic, sharp, blast, crush,
  fall, collision, burn, electrical, and chemical.
- 🛡️ Per-body-part protection with mechanism-specific mitigation.
- ❤️ Live simulated vitals, blood loss, consciousness, pain, and function.
- 🩸 Time-based bleeding with natural clotting for minor wounds.
- ⏱️ Physiological deterioration, respiratory arrest, and delayed death.
- 🧰 13 treatments with applicability rules, durations, and escalating
  recommendations.
- 🚦 START-inspired triage with green, yellow, red, and black categories.
- 🎮 Ready-to-use movement, aim, stamina, perception, and combat modifiers.
- 🔎 Structured queries, prognosis, trauma events, and a capped, filterable
  timeline.
- 💾 Plain-table snapshots that restore the complete simulation state exactly.
- 📋 Detailed and compact fixed-width reports that look the same on every Lua
  runtime.
- ✅ 72 framework-free tests, run on Lua 5.1 and Lua 5.3.

## 🆕 What's new in 3.1

Version 3.1 fixes simulation defects found in 3.0. See
[CHANGELOG.md](CHANGELOG.md) for the full list.

| | Fix |
| --- | --- |
| 🩹 | A later, weaker treatment no longer removes an injury's stabilized state. |
| 💾 | Snapshots now keep treatment effects, so restored vitals match exactly. |
| 🪦 | Deceased subjects have no vitals, function, care plan, or movement. |
| 🩸 | Minor and moderate bleeding clots over time instead of being fatal. |
| 🧰 | Repeating a treatment on the same injury has no extra effect. |
| ⏳ | Oxygen, airway support, analgesia, and IV fluids now wear off. |
| 🔢 | Reports print `HR: 72`, not `HR: 72.0`, on Lua 5.3 and newer. |
| 🕒 | History is capped at 1,000 entries and limited queries are fast. |
| 🚦 | The black "expectant" triage category is reachable when breathing stops. |
| 🎯 | Recommendations escalate, never suggest impossible care, and keep tourniquets on limbs. |
| 🎬 | An animated demo, an interactive replay, and section artwork. |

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

📦 The library uses only Lua's standard library and Lua 5.1-compatible syntax.
Copy the `lib` directory into a project and require the generator module.

## 🧪 Examples

Run any example from the repository root:

| Example | Demonstrates |
| --- | --- |
| 📋 `example_basic_injury_report.lua` | Seeded generation and reporting. |
| 🚗 `example_mechanism_driven_trauma.lua` | Collision and protection. |
| 🩹 `example_treatment_and_stabilization.lua` | Treatment and stabilization. |
| 🤖 `example_game_agent_integration.lua` | AI state and modifiers. |
| 💾 `example_persistence_and_replay.lua` | Save and timeline restoration. |
| 🎬 `example_collision_replay.lua` | The Vehicle Unit Alpha demo, with a restore check. |

```sh
lua example_treatment_and_stabilization.lua
```

Every example uses a fixed seed, so its output is reproducible.

## 🧠 How the engine is organized

The project keeps its large data sets apart from the simulation logic:

| Module | Responsibility |
| --- | --- |
| ⚙️ `lib/humanBodyInjuryGenerator.lua` | Core simulation and public API. |
| 🗂️ `lib/humanBodyInjuryCatalog.lua` | Body profiles and anatomical injury templates. |
| 🩺 `lib/humanBodyMedicalData.lua` | Gameplay medical data: severities, mechanisms, treatments, clotting. |

🎲 No module changes Lua's global random state. Each body owns an independent
random generator unless a custom source is supplied.

## 🧍 Anatomy profiles

![Anatomy profiles: nine classic parts, fourteen extended, or a custom set.](assets/banners/01-anatomy.webp)

The default `classic` profile keeps the original nine parts:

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

### ⚙️ Construction options

| Option | Description |
| --- | --- |
| `profile` | `"classic"` by default, or `"extended"`. |
| `bodyParts` | Custom ordered array of supported body-part names. |
| `injuryChance` | Default per-part generation probability from `0` to `1`. |
| `seed` | Finite numeric seed owned by this body. |
| `rng` | Custom random function or object with a `random` method. |
| `physiology` | Optional baseline vital values and blood volume. |
| `historyLimit` | Most timeline entries kept. `1000` by default; `false` keeps all. |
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

### 🎛️ Generation options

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

### 🧾 Injury records

Every record includes the original compatibility flags plus richer data:

```lua
record.id
record.name
record.bodyPart
record.region
record.severity
record.category
record.mechanism
record.isFatal
record.isBleeding           -- becomes false when the bleeding stops
record.isShellshocked
record.isShellShocked       -- compatibility alias
record.isInPain
record.painScore
record.bleedingRate         -- initial rate in mL per minute
record.bleedingType         -- "external", "vascular", "internal", or "none"
record.bleedingControl      -- 0 to 1, from treatment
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

Treatment and trauma add these optional fields when they apply:

```lua
record.painRelief            -- negative after a painful tourniquet
record.respiratoryRecovery
record.airwayRecovery
record.traumaIntensity
record.protectionMitigation
record.hemostasisHalfLifeMinutes -- per-injury clotting override
```

## 💥 Mechanism-driven trauma

![Trauma and protection: eleven mechanisms with protection for each body part.](assets/banners/02-trauma.webp)

`applyTrauma` creates one coherent event rather than checking every body part
independently:

```lua
local event = body:applyTrauma({
  mechanism = "blast",
  intensity = 0.75,
  count = 5,
  bodyParts = { "head", "torso", "leftArm", "rightArm" },
  allowFatal = false
})
```

🎚️ Intensity ranges from `0` to `1` and influences severity, while the mechanism
changes anatomical and injury-category weights. The returned event contains its
stable ID, time, mechanism, requested count, recorded injuries, and prevented
impacts.

Supported mechanism IDs:

```text
blunt  penetrating  ballistic  sharp  blast  crush
fall   collision    burn       electrical  chemical
```

Inspect their labels, descriptions, and weighting data programmatically:

```lua
local mechanisms = injuryGenerator.getTraumaMechanisms()
```

## 🦺 Protection and armor

Protection is a mitigation ratio from `0` to `1` for a body part:

```lua
body:setProtection("head", {
  all = 0.1,
  blunt = 0.6,
  ballistic = 0.8
})

local helmet = body:getProtection("head")
```

The greater of `all` and the exact mechanism value applies. Very low effective
intensity prevents an impact entirely; otherwise the reduced intensity lowers the
generated severity. Protection is saved in snapshots.

## 💓 Physiology and deterioration

![Physiology: track vitals and blood loss over time.](assets/banners/03-physiology.webp)

Each agent tracks baseline and current gameplay physiology:

- 🩸 blood volume, accumulated loss, deficit, and active bleeding rate;
- 💓 heart rate and systolic/diastolic pressure;
- 🫁 respiratory rate, oxygen saturation, and respiratory arrest;
- 🌡️ temperature, pain score, shock index, and condition status;
- 🧠 AVPU-style consciousness: `alert`, `voice`, `pain`, or `unresponsive`.

```lua
local vitals = body:getPhysiology()
print(vitals.heartRate)
print(vitals.systolicPressure, vitals.diastolicPressure)
print(vitals.oxygenSaturation)
print(vitals.bloodLossPercent)
print(vitals.respiratoryArrest, vitals.apneaMinutes)
```

Advance the simulation in minutes:

```lua
local progress = body:advanceTime(10, {
  allowDeath = true
})

print(progress.bloodLossMl, progress.died)
print(#progress.bleedingStopped) -- injury IDs whose bleeding stopped
```

After each step the engine recalculates vitals, consciousness, function, and
condition. Blood loss is integrated exactly, so one 60-minute step gives the same
result as sixty 1-minute steps.

### 🩸 Bleeding and natural clotting

Bleeding that can clot slows down exponentially from the moment of injury. The
table shows the half-life of untreated bleeding; a dash means it never stops
without treatment.

| Bleeding type | Minor | Moderate | Severe | Critical |
| --- | --- | --- | --- | --- |
| External | 3 min | 12 min | 120 min | — |
| Vascular | 5 min | 30 min | — | — |
| Internal | 10 min | 60 min | — | — |

External bleeding with a `custom` or unspecified severity clots with a 10-minute
half-life. Treatment control multiplies on top of clotting. When a time step
leaves a wound bleeding less than `0.1` mL per minute, its `isBleeding` flag turns
`false` and a `hemostasis` event is added to the timeline.

Override clotting for one injury with `hemostasisHalfLifeMinutes`, using a number
of minutes or `false` to stop it from clotting:

```lua
body:applyInjury("torso", {
  name = "cursed wound",
  severity = "moderate",
  isBleeding = true,
  hemostasisHalfLifeMinutes = false
})
```

### 💀 Deterioration and death

At extreme gameplay thresholds, `advanceTime` marks the subject dead unless
`allowDeath = false` is passed:

| Cause | Threshold |
| --- | --- |
| 🩸 Blood loss | 50% of baseline blood volume lost. |
| 🫁 Oxygen deprivation | Oxygen saturation at or below 50%. |
| 😮‍💨 Respiratory arrest | 4 minutes without breathing. |
| 📉 Shock | Systolic pressure at or below 35 with 35% blood loss. |

🫁 Breathing stops when the effective airway risk reaches `0.85`, such as from
traumatic airway swelling, or when total respiratory impact reaches `1.3`. The
respiratory rate drops to `0`, supplemental oxygen stops helping, and triage
becomes black **expectant** until treatment such as `airway_positioning` restores
breathing.

🪦 A deceased subject has no vital signs: heart rate, blood pressure, respiratory
rate, oxygen saturation, pain, active bleeding, and all function report `0`. Dead
bodies no longer lose blood.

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

![Triage and treatment: reassess the agent after treatment.](assets/banners/04-triage.webp)

Injury treatments need a target injury ID, body part, or predicate:

```lua
body:applyTreatment("tourniquet", injury.id)
body:applyTreatment("splint", "leftArm")
body:applyTreatment("burn_dressing", function(candidate)
  return candidate.category == "burn"
end)
```

Subject-level support takes no target and lasts for a limited time:

```lua
body:applyTreatment("oxygen")
body:applyTreatment("airway_positioning")
body:applyTreatment("analgesia", nil, { durationMinutes = 120 })
body:applyTreatment("iv_fluids", nil, { amount = 750 })
```

| Treatment ID | Scope | Gameplay effect |
| --- | --- | --- |
| 🤲 `direct_pressure` | Injury | Reduces external bleeding. |
| 🩹 `pressure_bandage` | Injury | Sustains external hemorrhage control. |
| 🧻 `wound_packing` | Injury | Strong control for deep or junctional wounds. |
| 🎗️ `tourniquet` | Injury | Near-total control of limb bleeding; adds 1 pain. |
| 🏥 `surgical_control` | Injury | Controls simulated internal bleeding. |
| 🦴 `splint` | Injury | Improves musculoskeletal function. |
| 🫁 `chest_seal` | Injury | Reduces penetrating chest impact. |
| 🔥 `burn_dressing` | Injury | Reduces burn pain and infection risk. |
| 🧪 `decontamination` | Injury | Reduces simulated chemical-exposure effects. |
| 😮‍💨 `airway_positioning` | Subject | Airway and oxygen support for 30 minutes. |
| 💨 `oxygen` | Subject | Raises oxygen saturation for 60 minutes. |
| 💊 `analgesia` | Subject | Reduces total pain for 240 minutes. |
| 💧 `iv_fluids` | Subject | Volume support that halves every 90 minutes. |

📏 Treatment rules:

- Each injury treatment takes effect once per injury. Different treatments still
  combine, for example direct pressure followed by a pressure bandage.
- Stabilization is never undone by a later treatment.
- Tourniquets apply to arms, hands, legs, and feet. Shoulders are junctional, so
  they need wound packing instead.
- Pass `durationMinutes` to change how long oxygen, airway support, or analgesia
  lasts. Repeating one of them starts a new period.
- IV fluids from every dose combine to at most half the baseline blood volume.
- Treating a dead subject requires `allowAfterDeath = true`.

`applyTreatment` returns a result with `applied`, `targetIds`, and, when nothing
was applied, a `reason`:

| Reason | Meaning |
| --- | --- |
| `"target not found"` | No injury matched the target. |
| `"treatment is not applicable"` | The treatment does not fit the matched injuries. |
| `"already applied"` | Every suitable injury already received this treatment. |
| `"volume support limit reached"` | IV fluid support is already at its limit. |
| `"subject is dead"` | The subject is dead and `allowAfterDeath` was not set. |

Ask for ordered, structured recommendations. Bleeding advice escalates as care is
given, for example direct pressure, then a pressure bandage, then wound packing:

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

Recommendations only list care that can still be applied, and a dead subject
receives none.

## 🚦 Triage, function, and game-agent effects

![Gameplay effects: adjust movement, aim and stamina.](assets/banners/05-gameplay.webp)

The triage result is structured for decision systems:

```lua
local triage = body:getTriageAssessment()
print(triage.category, triage.color, triage.priority)
print(triage.canWalk, triage.isBreathing)
print(triage.hasPerfusion, triage.followsCommands)
```

| Category | Color | Simulation meaning |
| --- | --- | --- |
| `minor` | 🟢 Green | Walking and passes immediate checks. |
| `delayed` | 🟡 Yellow | Injured without immediate red criteria. |
| `immediate` | 🔴 Red | Respiratory, perfusion, or command-following concern. |
| `expectant` | ⚫ Black | Not breathing; reposition the airway. |
| `deceased` | ⚫ Black | Agent is already marked dead. |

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

🎮 Every multiplier is `0` for a dead subject, so the code above stops corpses
from moving without extra checks.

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

Supported filters are `bodyPart`, `severity`, `category`, `mechanism`,
`isBleeding`, `isFatal`, and `isStabilized`.

`getPrognosis()` summarizes the current trend, triage category, longest recovery
estimate, need for advanced care, and active bleeding, respiratory, or
neurological threats:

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

Only `name` is required. Missing values are inferred from severity and name,
which also keeps v2 custom-injury code compatible.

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

The detailed report shows identity, life state, triage, totals, simulated vitals,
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

An excerpt of the output from `example_treatment_and_stabilization.lua`:

```text
+============================================================================================================+
|                                         MEDICAL ASSESSMENT REPORT                                          |
|                                          TRAUMA SIMULATION RECORD                                          |
+============================================================================================================+
| Subject      : Rescue Agent Bravo                                                                          |
| Status       : ALIVE                                                                                       |
| Priority     : URGENT                                                                                      |
| Triage       : DELAYED / YELLOW                                                                            |
| Profile      : EXTENDED (14 body parts)                                                                    |
+------------------------------------------------------------------------------------------------------------+
| PHYSIOLOGY & FUNCTION                                                                                      |
| HR: 83 bpm | BP: 117/75 | RR: 25 | SpO2: 85% | Pain: 7/10                                                  |
| State: SERIOUS | AVPU: VOICE | Blood loss: 0.7% | Active bleeding: 2.4 mL/min                              |
| Mobility: 7% | Dexterity: 39% | Overall function: 33% | Elapsed: 15 min                                    |
+------------------------------------------------------------------------------------------------------------+
```

📐 Widths from 72 to 160 are supported. Output uses plain ASCII borders for
reliable alignment in Windows terminals, IDE consoles, logs, and embedded engines.
Numbers are formatted the same way on every Lua runtime.

Use the compact layout for smaller consoles:

```lua
print(body:generateMedicalReport({
  layout = "compact",
  width = 80
}))
```

Programmatic systems should read `getSummary()` instead of parsing text:

```lua
local summary = body:getSummary()
print(summary.totalInjuries)
print(summary.bySeverity.critical or 0)
print(summary.byCategory.fracture or 0)
print(summary.activeBleedingRate)
print(summary.functionalStatus.mobility)
```

## 🕒 Trauma events and timeline

The engine records each change as a timeline entry:

| Type | Recorded when |
| --- | --- |
| 🩹 `injury` | An injury is added. |
| 💥 `trauma` | A trauma event is applied. |
| 🛡️ `protection` | Protection changes. |
| 🧰 `treatment` | A treatment is applied. |
| ⏱️ `progress` | Simulated time advances. |
| 🩸 `hemostasis` | A wound stops bleeding. |
| ❤️‍🩹 `healing` | An injury is healed. |
| 🧹 `clear_injuries` | Injuries are cleared. |
| 🔁 `revive` | The subject is revived. |
| 💀 `death` | The subject dies. |

```lua
local allHistory = body:getHistory()
local treatments = body:getHistory({ type = "treatment" })
local latest = body:getHistory({ limit = 10 })
local recent = body:getHistory({ sinceMinutes = 30 })
local traumaEvents = body:getTraumaEvents()
```

Each entry includes a stable event ID, simulation time, type, and structured
details, which suits combat logs, replays, analytics, and AI memory.

🧺 To keep memory flat in long sessions, a body keeps the newest 1,000 entries by
default. Set `historyLimit` to another positive integer, or to `false` to keep
everything. Queries with `limit` read only the newest entries, so they stay fast
however long the history is.

## 💾 Saving and restoring

![Save and replay: restore the agent, timeline and random state.](assets/banners/06-replay.webp)

`toTable()` returns plain Lua data for the serializer your game uses:

```lua
local snapshot = body:toTable()
local restored = injuryGenerator.restoreHumanBody(snapshot)
```

The snapshot preserves anatomy, life state, injuries, IDs, treatment effects,
simulation clock, physiology, active support, protection, trauma events, history,
the history limit, and the owned random-generator state. A restored body reports
the same vitals as the original. Restoration does not replay callbacks.

🔁 Version 2 and 3.0 snapshots remain loadable. Missing fields receive 3.1
defaults, and IV fluids saved by 3.0 start wearing off from the saved time.
Injury IDs decoded as floats, such as `3.0`, are stored as integers.

## 💚 Healing and lifecycle

```lua
body:healInjury("leftArm", injury.id)
body:healInjury("leftArm", "scratch", true)

body:clearInjuries("leftLeg") -- omit the part to clear the whole body
body:revive(true)              -- optionally remove fatal records
body:reset()                   -- clean injuries and simulation progress
```

Healing a fatal record does not revive the agent by itself. Life-state changes
stay explicit, so the host game's rules remain in control.

🔌 Callbacks connect the model to an event bus, ECS, behavior tree, or quest
system:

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

## 📖 API reference

### 📦 Module functions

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

### 🧍 Body methods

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

☝️ Body methods accept both the original dot style and the conventional colon
style. Existing calls such as `body.causeInjuries()` remain valid.

## ✅ Tests and formatting

Run the dependency-free test suite:

```sh
lua tests/run.lua
```

🟨 If Node.js is available, Fengari runs the same suite on Lua 5.3:

```sh
npx --yes --package fengari-node-cli fengari tests/run.lua
```

🎨 Check formatting with StyLua:

```sh
npx --yes @johnnymorganz/stylua-bin --check \
  lib/humanBodyInjuryCatalog.lua \
  lib/humanBodyInjuryGenerator.lua \
  lib/humanBodyMedicalData.lua \
  tests/run.lua \
  example_*.lua
```

The suite contains 72 tests. It covers the complete v2 surface, the v3 systems,
and a regression test for every 3.1 fix.

## 📚 Simulation design references

The game-facing concepts and terminology were informed by public emergency-care
material, while every numeric effect remains deliberately fictional and tuned for
gameplay:

- 🌍 [WHO Basic Emergency Care](https://www.who.int/teams/integrated-health-services/clinical-services-and-systems/emergency-and-critical-care/bec)
  informed the systematic breathing, circulation, and mental-status model.
- 🚦 [WHO Interagency Integrated Triage Tool](https://www.who.int/tools/triage)
  informed the use of red, yellow, and green urgency categories.
- ⭐ [HHS CHEMM START adult triage](https://chemm.hhs.gov/startalgotext.htm)
  informed the walking, breathing, perfusion, and command-following checks.
- 💓 [MedlinePlus vital signs](https://medlineplus.gov/ency/article/002341.htm)
  informed the default healthy-adult baseline ranges.
- 🩸 [American College of Surgeons Stop the Bleed](https://www.stopthebleed.org/about/faq/)
  informed the distinction between pressure, packing, and tourniquet actions.
- 🏥 [WHO Guidelines for Essential Trauma Care](https://www.who.int/publications/i/item/guidelines-for-essential-trauma-care)
  informed the emphasis on airway, breathing, shock, hemorrhage control, and
  structured reassessment.

These sources do not validate this library as a clinical tool. The implementation
favors predictable, configurable game behavior over medical fidelity.

## 🔄 Upgrading

### ⬆️ From 3.0 to 3.1

The public API is unchanged, but these fixes change simulation results:

- 🩸 Minor and moderate bleeding now clots. Set `hemostasisHalfLifeMinutes = false`
  on an injury to keep the old constant bleeding.
- ⏳ Oxygen, airway support, and analgesia expire, and IV fluids wear off.
- 🧰 Applying the same treatment to the same injury again returns
  `applied = false` with reason `"already applied"`.
- 🎗️ Tourniquets no longer apply to shoulders.
- 🪦 Dead subjects report zero vitals and function, get no recommendations, and
  reject treatment unless `allowAfterDeath = true`.
- 🫁 Airway risk of `0.85` or more stops breathing and can be fatal after 4
  minutes.
- 🕒 History keeps the newest 1,000 entries unless `historyLimit` is changed.
- 📋 `getTreatmentRecommendations()` suggests IV fluids from the circulatory
  deficit, which already accounts for fluids given.

### ⬆️ From v2

Most v2 code needs no changes:

- all former module functions and body methods remain;
- classic and extended body-part names are unchanged;
- original injury names remain in the catalog;
- all original Boolean fields remain on injury records;
- dot-style and colon-style calls both remain supported;
- old snapshots and minimal custom injuries are enriched automatically.

The main visible change is that reports include triage and physiology by default.
Set `includePhysiology = false` for the former compact information density.

## GitHub Pages

The public project page uses the same repository-name URL convention as Brian’s other projects: [https://brianlukonsolo.github.io/Human-Body-Injury-Generator/](https://brianlukonsolo.github.io/Human-Body-Injury-Generator/). Pages publishes from `main` → `/docs`, so commits pushed to `main` update the site automatically.

The static landing page includes a browser replay of recorded fictional gameplay values. It does not execute Lua, provide clinical guidance, or connect to a backend. Run the Lua examples to reproduce engine output.
