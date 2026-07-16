local injuryGenerator = require("lib.humanBodyInjuryGenerator")

local human = injuryGenerator.getHumanBody({
  profile = "extended",
  injuryChance = 0.2,
})

human:causeInjuries({ maxInjuries = 4 })

print(human:getPrettyMedicalReport("Lt. John Doe", {
  includeIds = true,
  width = 100,
}))
