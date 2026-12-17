-- Vehicle Unit Alpha: the scenario shown in the README demo animation and replay.
-- Fictional gameplay only. Run 'lua example_collision_replay.lua' from the repository root.
local engine = require("lib.humanBodyInjuryGenerator")
local seed = 202688
local name = "Vehicle Unit Alpha"
local agent = engine.getHumanBody({ profile = "extended", seed = seed })
agent:setProtection("head", { collision = 0.65, blunt = 0.50 })
agent:setProtection("torso", { collision = 0.45, blunt = 0.35 })

local frames = {}
local function record(stage, body)
  local effects = body:getGameplayEffects()
  local triage = body:getTriageAssessment()
  local vitals = body:getPhysiology()
  frames[#frames + 1] = {
    stage = stage,
    time = body.clockMinutes,
    effects = effects,
    triage = triage,
    vitals = vitals,
    summary = body:getSummary(),
    prognosis = body:getPrognosis(),
    historyCount = #body:getHistory(),
    injuries = body:getInjuries(),
  }
  print(
    string.format(
      "%-10s %3d min   %6.2f   %6.2f   %6.2f    %-8s  %-8s  %s",
      stage,
      body.clockMinutes,
      effects.movementSpeedMultiplier,
      effects.aimStabilityMultiplier,
      effects.staminaMultiplier,
      vitals.status,
      triage.category,
      tostring(triage.canWalk)
    )
  )
end

print(name .. " | Fictional gameplay only | Seed " .. seed)
print("Stage         Time     Move      Aim  Stamina    Status    Triage    Walk")
record("Baseline", agent)
local event = agent:applyTrauma({
  mechanism = "collision",
  intensity = 0.78,
  count = 3,
  allowFatal = false,
})
record("Impact", agent)
agent:advanceTime(10, { allowDeath = false })
record("Elapsed", agent)
assert(agent:applyTreatment("splint", 3).applied)
assert(agent:applyTreatment("pressure_bandage", 2).applied)
record("Treated", agent)

local snapshot = agent:toTable()
local restored = engine.restoreHumanBody(snapshot)
record("Restored", restored)

-- The restored agent must match the treated agent exactly.
local savedEffects = frames[4].effects
for key, value in pairs(savedEffects) do
  assert(value == frames[5].effects[key], "Mismatch in " .. key)
end
for _, field in ipairs({ "heartRate", "painScore", "shockIndex", "oxygenSaturation" }) do
  assert(frames[4].vitals[field] == frames[5].vitals[field], "Mismatch in " .. field)
end
assert(#agent:getHistory() == #restored:getHistory())
assert(snapshot.rngState == restored:toTable().rngState)
print("Restore check passed for gameplay effects, vitals, history length and RNG state.")
print(restored:getPrettyMedicalReport(name, { includeIds = true, width = 140 }))

return {
  name = name,
  seed = seed,
  profile = agent.profile,
  version = engine._VERSION,
  frames = frames,
  event = event,
  history = restored:getHistory(),
  saved = snapshot,
  restored = restored:toTable(),
}
