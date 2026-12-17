local data = {}

data.severityOrder = {
  minor = 1,
  moderate = 2,
  severe = 3,
  critical = 4,
}

-- Gameplay coefficients, not clinical predictions.
data.severityDefaults = {
  minor = {
    painScore = 2,
    bleedingRate = 1,
    functionLoss = 0.05,
    consciousnessImpact = 0,
    respiratoryImpact = 0,
    infectionRisk = 0.03,
    recoveryMinutes = 720,
  },
  moderate = {
    painScore = 5,
    bleedingRate = 6,
    functionLoss = 0.2,
    consciousnessImpact = 0.05,
    respiratoryImpact = 0.03,
    infectionRisk = 0.12,
    recoveryMinutes = 4320,
  },
  severe = {
    painScore = 8,
    bleedingRate = 22,
    functionLoss = 0.55,
    consciousnessImpact = 0.18,
    respiratoryImpact = 0.12,
    infectionRisk = 0.28,
    recoveryMinutes = 20160,
  },
  critical = {
    painScore = 10,
    bleedingRate = 65,
    functionLoss = 0.9,
    consciousnessImpact = 0.45,
    respiratoryImpact = 0.35,
    infectionRisk = 0.45,
    recoveryMinutes = 60480,
  },
  custom = {
    painScore = 4,
    bleedingRate = 4,
    functionLoss = 0.15,
    consciousnessImpact = 0.02,
    respiratoryImpact = 0,
    infectionRisk = 0.1,
    recoveryMinutes = 1440,
  },
  unspecified = {
    painScore = 4,
    bleedingRate = 4,
    functionLoss = 0.15,
    consciousnessImpact = 0.02,
    respiratoryImpact = 0,
    infectionRisk = 0.1,
    recoveryMinutes = 1440,
  },
}

data.mechanisms = {
  blunt = {
    label = "Blunt impact",
    description = "Direct impact, strike, debris, or other non-penetrating force.",
    regionWeights = {
      head = 1.1,
      neck = 0.5,
      shoulder = 1,
      arm = 1,
      hand = 0.7,
      torso = 1.4,
      pelvis = 0.8,
      leg = 1.2,
      foot = 0.6,
    },
    categories = { contusion = 1.5, fracture = 1.3, soft_tissue = 1, neurological = 0.7 },
  },
  penetrating = {
    label = "Penetrating trauma",
    description = "A projectile or object enters tissue.",
    regionWeights = {
      head = 0.7,
      neck = 0.5,
      shoulder = 0.8,
      arm = 1,
      hand = 0.5,
      torso = 1.6,
      pelvis = 0.8,
      leg = 1.1,
      foot = 0.4,
    },
    categories = { penetrating = 2, laceration = 1.2, vascular = 1.4, organ = 1.4 },
  },
  ballistic = {
    label = "Ballistic trauma",
    description = "High-energy projectile trauma with a possible exit wound.",
    regionWeights = {
      head = 0.6,
      neck = 0.35,
      shoulder = 0.7,
      arm = 1,
      hand = 0.35,
      torso = 1.8,
      pelvis = 0.8,
      leg = 1.1,
      foot = 0.25,
    },
    categories = { ballistic = 2.2, penetrating = 1.4, vascular = 1.3, fracture = 1.1 },
    severityBias = 0.25,
  },
  sharp = {
    label = "Sharp-force trauma",
    description = "Cutting, slashing, or stabbing force.",
    regionWeights = {
      head = 0.7,
      neck = 0.8,
      shoulder = 0.8,
      arm = 1.2,
      hand = 1.2,
      torso = 1.4,
      pelvis = 0.6,
      leg = 1,
      foot = 0.4,
    },
    categories = { laceration = 1.7, penetrating = 1.6, tendon = 1.1, vascular = 1.2 },
  },
  blast = {
    label = "Blast trauma",
    description = "Combined pressure, fragmentation, impact, and thermal trauma.",
    regionWeights = {
      head = 1,
      neck = 0.5,
      shoulder = 0.8,
      arm = 1,
      hand = 0.7,
      torso = 1.5,
      pelvis = 0.7,
      leg = 1.1,
      foot = 0.7,
    },
    categories = { blast = 2.3, respiratory = 1.2, neurological = 1, penetrating = 0.8, burn = 0.8 },
    severityBias = 0.2,
  },
  crush = {
    label = "Crush trauma",
    description = "Sustained compression with tissue, nerve, bone, or vascular damage.",
    regionWeights = {
      head = 0.5,
      neck = 0.3,
      shoulder = 0.8,
      arm = 1.1,
      hand = 1,
      torso = 1.3,
      pelvis = 1.3,
      leg = 1.4,
      foot = 1,
    },
    categories = { crush = 2.3, fracture = 1.2, vascular = 0.8, soft_tissue = 0.8 },
    severityBias = 0.15,
  },
  fall = {
    label = "Fall",
    description = "Ground impact after a fall from standing or height.",
    regionWeights = {
      head = 1,
      neck = 0.55,
      shoulder = 1.1,
      arm = 0.9,
      hand = 0.9,
      torso = 1,
      pelvis = 1.2,
      leg = 1.3,
      foot = 1,
    },
    categories = { fracture = 1.5, contusion = 1.1, sprain = 1.1, neurological = 0.6 },
  },
  collision = {
    label = "Vehicle collision",
    description = "Rapid acceleration, deceleration, restraint, and impact forces.",
    regionWeights = {
      head = 1.1,
      neck = 1,
      shoulder = 0.7,
      arm = 0.8,
      hand = 0.5,
      torso = 1.5,
      pelvis = 1.2,
      leg = 1.2,
      foot = 0.5,
    },
    categories = { fracture = 1.4, contusion = 1.2, neurological = 0.9, organ = 1.1 },
    severityBias = 0.1,
  },
  burn = {
    label = "Thermal burn",
    description = "Heat, flame, or scald exposure.",
    regionWeights = {
      head = 0.8,
      neck = 0.7,
      shoulder = 0.8,
      arm = 1,
      hand = 1,
      torso = 1.2,
      pelvis = 0.5,
      leg = 1,
      foot = 0.8,
    },
    categories = { burn = 3, respiratory = 0.5 },
  },
  electrical = {
    label = "Electrical injury",
    description = "Electrical current, arc, or lightning exposure.",
    regionWeights = {
      head = 0.6,
      neck = 0.4,
      shoulder = 0.7,
      arm = 1.1,
      hand = 1.4,
      torso = 1.3,
      pelvis = 0.4,
      leg = 0.8,
      foot = 1,
    },
    categories = { electrical = 3, burn = 1.1, cardiac = 0.8, neurological = 0.8 },
    severityBias = 0.1,
  },
  chemical = {
    label = "Chemical exposure",
    description = "Corrosive or toxic chemical contact.",
    regionWeights = {
      head = 1,
      neck = 0.6,
      shoulder = 0.7,
      arm = 1,
      hand = 1.2,
      torso = 1,
      pelvis = 0.4,
      leg = 0.8,
      foot = 0.7,
    },
    categories = { chemical = 3, burn = 1.4, respiratory = 0.7 },
  },
}

data.treatments = {
  direct_pressure = {
    label = "Direct pressure",
    scope = "injury",
    requires = "bleeding",
    bleedingControl = 0.65,
    description = "Reduces external bleeding while maintained.",
  },
  pressure_bandage = {
    label = "Pressure bandage",
    scope = "injury",
    requires = "bleeding",
    bleedingControl = 0.75,
    description = "Sustains pressure over an external wound.",
  },
  wound_packing = {
    label = "Wound packing",
    scope = "injury",
    requires = "bleeding",
    bleedingControl = 0.88,
    description = "Controls bleeding from a deep wound in the simulation.",
  },
  surgical_control = {
    label = "Surgical bleeding control",
    scope = "injury",
    requires = "internal_bleeding",
    bleedingControl = 0.96,
    respiratoryRecovery = 0.1,
    description = "Represents definitive control of internal bleeding in gameplay.",
  },
  tourniquet = {
    label = "Tourniquet",
    scope = "injury",
    requires = "extremity_bleeding",
    bleedingControl = 0.98,
    painDelta = 1,
    description = "Nearly stops simulated limb bleeding and adds one point of pain.",
  },
  splint = {
    label = "Splint",
    scope = "injury",
    requires = "musculoskeletal",
    functionRecovery = 0.2,
    painRelief = 1,
    description = "Stabilizes a fracture, sprain, or dislocation.",
  },
  chest_seal = {
    label = "Chest seal",
    scope = "injury",
    requires = "chest_wound",
    respiratoryRecovery = 0.28,
    description = "Mitigates respiratory impact from a penetrating chest wound.",
  },
  airway_positioning = {
    label = "Airway positioning",
    scope = "subject",
    oxygenSupport = 3,
    airwayRecovery = 0.25,
    durationMinutes = 30,
    description = "Provides temporary simulated airway support.",
  },
  oxygen = {
    label = "Supplemental oxygen",
    scope = "subject",
    oxygenSupport = 8,
    durationMinutes = 60,
    description = "Raises simulated oxygen saturation while active.",
  },
  analgesia = {
    label = "Analgesia",
    scope = "subject",
    painRelief = 3,
    durationMinutes = 240,
    description = "Reduces the subject's simulated pain score while active.",
  },
  iv_fluids = {
    label = "IV fluids",
    scope = "subject",
    volumeSupport = 500,
    volumeHalfLifeMinutes = 90,
    description = "Adds circulatory volume support that wears off over time.",
  },
  burn_dressing = {
    label = "Burn dressing",
    scope = "injury",
    requires = "burn",
    painRelief = 1,
    infectionReduction = 0.18,
    description = "Protects a simulated burn and reduces its pain and infection risk.",
  },
  decontamination = {
    label = "Decontamination",
    scope = "injury",
    requires = "chemical",
    painRelief = 1,
    infectionReduction = 0.22,
    description = "Reduces ongoing effects of a simulated chemical exposure.",
  },
}

-- Half-life, in minutes, of untreated bleeding that clots on its own. A missing
-- entry means the bleeding does not stop without treatment.
data.naturalHemostasis = {
  external = {
    minor = 3,
    moderate = 12,
    severe = 120,
    custom = 10,
    unspecified = 10,
  },
  vascular = {
    minor = 5,
    moderate = 30,
  },
  internal = {
    minor = 10,
    moderate = 60,
  },
}

-- Bleeding slower than this, in mL per minute, is treated as stopped.
data.bleedingStopThreshold = 0.1

-- Minutes a subject survives in simulated respiratory arrest.
data.apneaToleranceMinutes = 4

-- Regions where a tourniquet can be applied. Shoulders are junctional.
data.tourniquetRegions = {
  arm = true,
  hand = true,
  leg = true,
  foot = true,
}

data.baselinePhysiology = {
  bloodVolumeMl = 5000,
  heartRate = 72,
  systolicPressure = 118,
  diastolicPressure = 76,
  respiratoryRate = 16,
  oxygenSaturation = 98,
  temperatureC = 37,
}

local function contains(value, needle)
  return string.find(string.lower(value), needle, 1, true) ~= nil
end

function data.inferCategory(name)
  if contains(name, "burn") or contains(name, "scald") then
    return "burn"
  elseif contains(name, "gunshot") or contains(name, "ballistic") then
    return "ballistic"
  elseif contains(name, "blast") or contains(name, "barotrauma") then
    return "blast"
  elseif contains(name, "amputation") or contains(name, "laceration") or contains(name, "cut") then
    return "laceration"
  elseif contains(name, "penetrating") or contains(name, "puncture") or contains(name, "stab") then
    return "penetrating"
  elseif contains(name, "fracture") or contains(name, "broken") then
    return "fracture"
  elseif contains(name, "dislocat") then
    return "dislocation"
  elseif contains(name, "sprain") or contains(name, "strain") then
    return "sprain"
  elseif contains(name, "crush") or contains(name, "compartment") then
    return "crush"
  elseif contains(name, "tendon") or contains(name, "ligament") then
    return "tendon"
  elseif contains(name, "arter") or contains(name, "vascular") or contains(name, "hemorrhage") then
    return "vascular"
  elseif
    contains(name, "lung")
    or contains(name, "pneum")
    or contains(name, "airway")
    or contains(name, "trache")
  then
    return "respiratory"
  elseif contains(name, "heart") or contains(name, "cardiac") or contains(name, "myocard") then
    return "cardiac"
  elseif contains(name, "brain") or contains(name, "concussion") or contains(name, "spinal") then
    return "neurological"
  elseif
    contains(name, "organ")
    or contains(name, "spleen")
    or contains(name, "liver")
    or contains(name, "kidney")
  then
    return "organ"
  elseif contains(name, "bruise") or contains(name, "contusion") or contains(name, "hematoma") then
    return "contusion"
  end
  return "soft_tissue"
end

local categoryMechanisms = {
  ballistic = { "ballistic" },
  blast = { "blast" },
  burn = { "burn", "blast", "chemical", "electrical" },
  chemical = { "chemical" },
  electrical = { "electrical" },
  penetrating = { "penetrating", "sharp", "ballistic", "blast" },
  laceration = { "sharp", "penetrating", "ballistic", "blast" },
  fracture = { "blunt", "fall", "collision", "crush", "ballistic", "blast" },
  dislocation = { "blunt", "fall", "collision", "crush" },
  sprain = { "blunt", "fall", "collision" },
  crush = { "crush", "collision", "blast" },
  tendon = { "sharp", "blunt", "crush" },
  vascular = { "penetrating", "sharp", "ballistic", "blunt", "crush", "collision" },
  respiratory = { "blunt", "penetrating", "ballistic", "blast", "collision", "chemical", "burn" },
  cardiac = { "blunt", "collision", "electrical", "blast" },
  neurological = { "blunt", "fall", "collision", "blast", "electrical" },
  organ = { "blunt", "penetrating", "ballistic", "collision", "crush", "blast" },
  contusion = { "blunt", "fall", "collision", "crush", "blast" },
  soft_tissue = { "blunt", "fall", "collision", "sharp", "blast", "crush" },
}

function data.inferMechanisms(name, category)
  category = category or data.inferCategory(name)
  return categoryMechanisms[category] or categoryMechanisms.soft_tissue
end

function data.supportsMechanism(template, mechanism)
  if mechanism == nil then
    return true
  end
  local mechanisms = template.mechanisms or data.inferMechanisms(template.name, template.category)
  for index = 1, #mechanisms do
    if mechanisms[index] == mechanism then
      return true
    end
  end
  return false
end

function data.defaultFor(severity, field)
  local defaults = data.severityDefaults[severity] or data.severityDefaults.unspecified
  return defaults[field]
end

return data
