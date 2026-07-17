local injuryGenerator = require("lib.humanBodyInjuryGenerator")

local subject = injuryGenerator.getHumanBody({
  profile = "extended",
  injuryChance = 0.28,
  seed = 202601,
})

local injuries, anyFatal = subject:causeInjuries({
  maxInjuries = 4,
  allowFatal = false,
})

print("Generated injuries: " .. #injuries)
print("Fatal event: " .. tostring(anyFatal))
print()
print(subject:getPrettyMedicalReport("Patrol Agent 12", {
  includeIds = true,
  width = 100,
}))
