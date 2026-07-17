local injuryGenerator = require("lib.humanBodyInjuryGenerator")

local agent = {
  name = "Sentinel-04",
  state = "patrolling",
  movementSpeed = 10,
  baseMovementSpeed = 6,
  body = injuryGenerator.getHumanBody({ profile = "extended", seed = 202604 }),
}

local function updateAgentFromInjuries(target)
  local effects = target.body:getGameplayEffects()
  local triage = target.body:getTriageAssessment()

  target.movementSpeed = target.baseMovementSpeed * effects.movementSpeedMultiplier
  if not effects.isConscious then
    target.state = "incapacitated"
  elseif triage.category == "immediate" then
    target.state = "seeking_emergency_aid"
  elseif not effects.canFight then
    target.state = "withdrawing"
  elseif not effects.canSprint then
    target.state = "injured_combat"
  else
    target.state = "combat_ready"
  end

  return effects, triage
end

agent.body:applyTrauma({
  mechanism = "blast",
  intensity = 0.68,
  count = 4,
  allowFatal = false,
})

local effects, triage = updateAgentFromInjuries(agent)

print("Agent: " .. agent.name)
print("State: " .. agent.state)
print(string.format("Movement speed: %.2f / %.2f", agent.movementSpeed, agent.baseMovementSpeed))
print(string.format("Aim stability: %.0f%%", effects.aimStabilityMultiplier * 100))
print(string.format("Stamina: %.0f%%", effects.staminaMultiplier * 100))
print("Triage: " .. string.upper(triage.category) .. " / " .. string.upper(triage.color))
