local injuryGenerator = require("lib.humanBodyInjuryGenerator")

local original = injuryGenerator.getHumanBody({
  profile = "extended",
  seed = 202605,
})

original:applyTrauma({
  mechanism = "fall",
  intensity = 0.55,
  count = 3,
  allowFatal = false,
})
original:advanceTime(5, { allowDeath = false })

-- The library returns plain Lua tables; serialize them using your engine's
-- preferred JSON, binary, or save-game format.
local saveData = original:toTable()
local restored = injuryGenerator.restoreHumanBody(saveData)

print("Restored profile: " .. restored.profile)
print("Restored clock: " .. restored.clockMinutes .. " minutes")
print("Restored injuries: " .. restored:getSummary().totalInjuries)
print("Restored trauma events: " .. #restored:getTraumaEvents())
print("Restored history entries: " .. #restored:getHistory())

print()
print("Latest timeline entries:")
for _, entry in ipairs(restored:getHistory({ limit = 4 })) do
  print(string.format("  #%d  t=%g  %s", entry.id, entry.timeMinutes, entry.type))
end
