local injuryGenerator = require("lib.humanBodyInjuryGenerator")

local subject = injuryGenerator.getHumanBody({
  profile = "extended",
  seed = 202603,
})

local legWound = subject:applyInjury("leftLeg", {
  name = "femoral artery laceration",
  severity = "critical",
  category = "vascular",
  mechanism = "sharp",
  isFatal = false,
  isBleeding = true,
  isShellshocked = true,
  isInPain = true,
  bleedingRate = 120,
  bleedingType = "vascular",
  painScore = 9,
  functionLoss = 0.9,
})

subject:applyInjury("leftArm", {
  name = "ulnar fracture",
  severity = "severe",
  category = "fracture",
  mechanism = "blunt",
  isFatal = false,
  isBleeding = false,
  isShellshocked = false,
  isInPain = true,
  painScore = 8,
  functionLoss = 0.65,
})

print("Initial recommendations:")
for _, recommendation in ipairs(subject:getTreatmentRecommendations()) do
  print(
    string.format(
      "  P%d %-22s %s",
      recommendation.priority,
      recommendation.label,
      recommendation.reason
    )
  )
end

subject:applyTreatment("tourniquet", legWound.id)
subject:applyTreatment("splint", "leftArm")
subject:applyTreatment("analgesia")
subject:advanceTime(15, { allowDeath = false })

local physiology = subject:getPhysiology()
print()
print(
  string.format(
    "After stabilization: blood loss %.1f%%, active bleeding %.2f mL/min, pain %.1f/10",
    physiology.bloodLossPercent,
    physiology.activeBleedingRate,
    physiology.painScore
  )
)
print()
print(subject:getPrettyMedicalReport("Rescue Agent Bravo", {
  includeIds = true,
  width = 110,
}))
