local injuryGenerator = require("lib.humanBodyInjuryGenerator")

local subject = injuryGenerator.getHumanBody({
  profile = "extended",
  seed = 202602,
})

subject:setProtection("head", { collision = 0.65, blunt = 0.5 })
subject:setProtection("torso", { collision = 0.45, blunt = 0.35 })

local event = subject:applyTrauma({
  mechanism = "collision",
  intensity = 0.78,
  count = 5,
  allowFatal = false,
})

print(
  string.format("Trauma event #%d: %s (intensity %.2f)", event.id, event.label, event.intensity)
)
print("Recorded injuries: " .. #event.injuries)
print("Impacts prevented by protection: " .. #event.prevented)
print()
print(subject:getPrettyMedicalReport("Vehicle Unit Alpha", {
  includeIds = true,
  width = 110,
}))
