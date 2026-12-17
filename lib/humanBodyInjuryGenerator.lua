local catalog = require("lib.humanBodyInjuryCatalog")
local medical = require("lib.humanBodyMedicalData")

local M = {
  _VERSION = "3.1.0",
}

local DEFAULT_HISTORY_LIMIT = 1000

local RNG_MODULUS = 2147483647
local RNG_MULTIPLIER = 48271

local function timeSeed()
  if type(os) == "table" and type(os.time) == "function" then
    return os.time()
  end
  return 1
end

local function clone(value, seen)
  if type(value) ~= "table" then
    return value
  end

  seen = seen or {}
  if seen[value] then
    return seen[value]
  end

  local copy = {}
  seen[value] = copy
  for key, item in pairs(value) do
    copy[clone(key, seen)] = clone(item, seen)
  end
  return copy
end

local function copyArray(values)
  local result = {}
  for index = 1, #values do
    result[index] = values[index]
  end
  return result
end

local function expectTable(value, name)
  if value == nil then
    return {}
  end
  if type(value) ~= "table" then
    error((name or "value") .. " must be a table", 3)
  end
  return value
end

local function probability(value, name, default)
  if value == nil then
    return default
  end
  if type(value) ~= "number" or value ~= value or value < 0 or value > 1 then
    error((name or "probability") .. " must be a number between 0 and 1", 3)
  end
  return value
end

local function isUnitInterval(value)
  return type(value) == "number" and value == value and value >= 0 and value < 1
end

local function normalizeSeed(seed)
  if seed == nil then
    seed = timeSeed()
  end
  if type(seed) ~= "number" then
    error("seed must be a number", 3)
  end
  if seed ~= seed or seed == math.huge or seed == -math.huge then
    error("seed must be a finite number", 3)
  end

  seed = math.floor(seed) % RNG_MODULUS
  if seed <= 0 then
    seed = 1
  end
  return seed
end

function M.newRandom(seed)
  local state = normalizeSeed(seed)
  local rng = {}

  function rng:random()
    state = (state * RNG_MULTIPLIER) % RNG_MODULUS
    return state / RNG_MODULUS
  end

  function rng:integer(minimum, maximum)
    if type(minimum) ~= "number" or type(maximum) ~= "number" then
      error("minimum and maximum must be numbers", 2)
    end
    minimum = math.floor(minimum)
    maximum = math.floor(maximum)
    if minimum > maximum then
      error("minimum must not be greater than maximum", 2)
    end
    return minimum + math.floor(self:random() * (maximum - minimum + 1))
  end

  function rng:boolean(chance)
    chance = probability(chance, "chance", 0.5)
    return self:random() < chance
  end

  function rng:getState()
    return state
  end

  function rng:setState(newState)
    state = normalizeSeed(newState)
    return state
  end

  return rng
end

local defaultRng = M.newRandom(timeSeed())

local function asRng(candidate, fallback)
  if candidate == nil then
    return fallback
  end
  if type(candidate) == "function" then
    local callback = candidate
    return {
      random = function()
        local value = callback()
        if not isUnitInterval(value) then
          error("custom random function must return a number in [0, 1)", 3)
        end
        return value
      end,
    }
  end
  if type(candidate) ~= "table" or type(candidate.random) ~= "function" then
    error("rng must be a random function or an object with a random method", 3)
  end
  return candidate
end

local function nextRandom(rng)
  local value = rng:random()
  if not isUnitInterval(value) then
    error("rng:random() must return a number in [0, 1)", 3)
  end
  return value
end

function M.seedRandomGenerator(seed)
  defaultRng = M.newRandom(seed)
  return defaultRng:getState()
end

function M.randomBoolean(chance, rng)
  chance = probability(chance, "chance", 0.5)
  return nextRandom(asRng(rng, defaultRng)) < chance
end

-- Compatibility helper. For n > 0, true has a 1 / (n + 1) chance; n = 0 is false.
function M.generateRandomTrueOrFalse(unlikelyhoodChanceOfBoolTrueAsInt, rng)
  local chance = 0.5
  if unlikelyhoodChanceOfBoolTrueAsInt ~= nil then
    local value = unlikelyhoodChanceOfBoolTrueAsInt
    if type(value) ~= "number" or value < 0 or value ~= math.floor(value) then
      error("unlikelyhoodChanceOfBoolTrueAsInt must be a non-negative integer", 2)
    end
    chance = value == 0 and 0 or 1 / (value + 1)
  end
  return M.randomBoolean(chance, rng)
end

local function regionFor(value)
  if catalog.regions[value] then
    return value
  end
  return catalog.bodyPartToRegion[value]
end

function M.getBodyParts(profile)
  profile = profile or "classic"
  if not catalog.profiles[profile] then
    error("unknown body profile: " .. tostring(profile), 2)
  end
  return copyArray(catalog.profiles[profile])
end

function M.getInjuryCatalog(bodyPartOrRegion)
  if bodyPartOrRegion == nil then
    return clone(catalog.regions)
  end

  local region = regionFor(bodyPartOrRegion)
  if not region then
    error("unknown body part or region: " .. tostring(bodyPartOrRegion), 2)
  end
  return clone(catalog.regions[region])
end

function M.getTraumaMechanisms()
  return clone(medical.mechanisms)
end

function M.getTreatmentCatalog()
  return clone(medical.treatments)
end

function M.getCatalogStats()
  local stats = { regions = 0, templates = 0, names = {}, bySeverity = {}, byCategory = {} }
  for _, templates in pairs(catalog.regions) do
    stats.regions = stats.regions + 1
    for index = 1, #templates do
      local template = templates[index]
      stats.templates = stats.templates + 1
      stats.names[template.name] = true
      local severity = template.severity or "unspecified"
      local category = template.category or medical.inferCategory(template.name)
      stats.bySeverity[severity] = (stats.bySeverity[severity] or 0) + 1
      stats.byCategory[category] = (stats.byCategory[category] or 0) + 1
    end
  end
  local distinctNames = 0
  for _ in pairs(stats.names) do
    distinctNames = distinctNames + 1
  end
  stats.distinctNames = distinctNames
  stats.names = nil
  return stats
end

local function severityMatches(filter, severity)
  if filter == nil then
    return true
  end
  if type(filter) == "string" then
    return filter == severity
  end
  if type(filter) ~= "table" then
    error("severity must be a string or table", 3)
  end
  if filter[severity] == true then
    return true
  end
  for index = 1, #filter do
    if filter[index] == severity then
      return true
    end
  end
  return false
end

local function templateWeight(template, options)
  local weight = template.weight == nil and 1 or template.weight
  if options.mechanism ~= nil then
    local mechanism = medical.mechanisms[options.mechanism]
    if not mechanism then
      error("unknown trauma mechanism: " .. tostring(options.mechanism), 3)
    end
    if not medical.supportsMechanism(template, options.mechanism) then
      return 0
    end
    local category = template.category or medical.inferCategory(template.name)
    weight = weight * (mechanism.categories[category] or 1)
  end
  return weight
end

local function selectTemplate(region, options, rng)
  local templates = options.catalog or catalog.regions[region]
  if type(templates) ~= "table" or #templates == 0 then
    error("injury catalog for " .. region .. " must be a non-empty array", 3)
  end

  local totalWeight = 0
  local matchCount = 0
  if options.name ~= nil and (type(options.name) ~= "string" or options.name == "") then
    error("injury name must be a non-empty string", 3)
  end
  for index = 1, #templates do
    local template = templates[index]
    if type(template) ~= "table" or type(template.name) ~= "string" or template.name == "" then
      error("every injury template must have a non-empty name", 3)
    end
    if
      template.severity ~= nil
      and (type(template.severity) ~= "string" or template.severity == "")
    then
      error("injury template severity must be a non-empty string", 3)
    end
    local weight = templateWeight(template, options)
    if type(weight) ~= "number" or weight < 0 then
      error("injury weights must be non-negative numbers", 3)
    end
    if
      weight > 0
      and (options.name == nil or options.name == template.name)
      and severityMatches(options.severity, template.severity or "unspecified")
    then
      totalWeight = totalWeight + weight
      matchCount = matchCount + 1
    end
  end

  if matchCount == 0 then
    local detail = options.name and (" named '" .. tostring(options.name) .. "'") or ""
    error("no matching " .. region .. " injury" .. detail, 3)
  end

  local roll = nextRandom(rng) * totalWeight
  local upperBound = 0
  local lastMatch
  for index = 1, #templates do
    local template = templates[index]
    local weight = templateWeight(template, options)
    if
      weight > 0
      and (options.name == nil or options.name == template.name)
      and severityMatches(options.severity, template.severity or "unspecified")
    then
      lastMatch = template
      upperBound = upperBound + weight
      if roll < upperBound then
        return template
      end
    end
  end
  return lastMatch
end

local function resolveFlag(value, rng)
  if value == nil then
    return false
  end
  if type(value) == "boolean" then
    return value
  end
  return nextRandom(rng) < probability(value, "injury flag probability")
end

local function boundedNumber(value, name, default, minimum, maximum)
  if value == nil then
    return default
  end
  if type(value) ~= "number" or value ~= value then
    error(name .. " must be a number", 3)
  end
  if minimum ~= nil and value < minimum then
    error(name .. " must be at least " .. minimum, 3)
  end
  if maximum ~= nil and value > maximum then
    error(name .. " must be at most " .. maximum, 3)
  end
  return value
end

local function defaultBleedingType(category, isBleeding)
  if not isBleeding then
    return "none"
  elseif category == "organ" or category == "cardiac" or category == "respiratory" then
    return "internal"
  elseif category == "vascular" then
    return "vascular"
  end
  return "external"
end

local function generateInjury(region, options, fallbackRng)
  options = expectTable(options, "options")
  local rng = asRng(options.rng, fallbackRng)
  local template = selectTemplate(region, options, rng)
  local isFatal = resolveFlag(template.fatal, rng)
  if options.allowFatal == false then
    isFatal = false
  end
  local isShellshocked = resolveFlag(template.shellshocked, rng)
  local isBleeding = resolveFlag(template.bleeding, rng)
  local isInPain = resolveFlag(template.pain, rng)
  local severity = template.severity or "unspecified"
  local category = template.category or medical.inferCategory(template.name)
  local mechanisms = template.mechanisms or medical.inferMechanisms(template.name, category)

  local result = {
    name = template.name,
    severity = severity,
    region = region,
    source = "generated",
    isFatal = isFatal,
    isBleeding = isBleeding,
    isShellshocked = isShellshocked,
    isShellShocked = isShellshocked,
    isInPain = isInPain,
    category = category,
    mechanism = options.mechanism,
    mechanisms = clone(mechanisms),
    painScore = isInPain and boundedNumber(
      template.painScore,
      "painScore",
      medical.defaultFor(severity, "painScore"),
      0,
      10
    ) or 0,
    bleedingRate = isBleeding and boundedNumber(
      template.bleedingRate,
      "bleedingRate",
      medical.defaultFor(severity, "bleedingRate"),
      0
    ) or 0,
    bleedingType = template.bleedingType or defaultBleedingType(category, isBleeding),
    bleedingControl = 0,
    functionLoss = boundedNumber(
      template.functionLoss,
      "functionLoss",
      medical.defaultFor(severity, "functionLoss"),
      0,
      1
    ),
    consciousnessImpact = boundedNumber(
      template.consciousnessImpact,
      "consciousnessImpact",
      medical.defaultFor(severity, "consciousnessImpact"),
      0,
      1
    ),
    respiratoryImpact = boundedNumber(
      template.respiratoryImpact,
      "respiratoryImpact",
      medical.defaultFor(severity, "respiratoryImpact"),
      0,
      1
    ),
    airwayRisk = boundedNumber(template.airwayRisk, "airwayRisk", 0, 0, 1),
    infectionRisk = boundedNumber(
      template.infectionRisk,
      "infectionRisk",
      medical.defaultFor(severity, "infectionRisk"),
      0,
      1
    ),
    recoveryMinutes = boundedNumber(
      template.recoveryMinutes,
      "recoveryMinutes",
      medical.defaultFor(severity, "recoveryMinutes"),
      0
    ),
    elapsedMinutes = 0,
    isStabilized = false,
    treatments = {},
  }
  if template.tissues then
    result.tissues = clone(template.tissues)
  end
  if template.metadata then
    result.metadata = clone(template.metadata)
  end
  if template.hemostasisHalfLifeMinutes ~= nil then
    result.hemostasisHalfLifeMinutes = template.hemostasisHalfLifeMinutes
  end
  return result
end

function M.generateInjury(bodyPartOrRegion, options)
  local region = regionFor(bodyPartOrRegion)
  if not region then
    error("unknown body part or region: " .. tostring(bodyPartOrRegion), 2)
  end
  return generateInjury(region, options, defaultRng)
end

local generatorRegions = {
  getRandomLegInjury = "leg",
  getRandomArmInjury = "arm",
  getRandomTorsoInjury = "torso",
  getRandomShoulderInjury = "shoulder",
  getRandomNeckInjury = "neck",
  getRandomHeadInjury = "head",
  getRandomHandInjury = "hand",
  getRandomFootInjury = "foot",
  getRandomPelvisInjury = "pelvis",
}

for functionName, region in pairs(generatorRegions) do
  local targetRegion = region
  M[functionName] = function(options)
    return generateInjury(targetRegion, options, defaultRng)
  end
end

local function normalizeBodyParts(options)
  if options.bodyParts == nil then
    return M.getBodyParts(options.profile or "classic"), options.profile or "classic"
  end
  if type(options.bodyParts) ~= "table" or #options.bodyParts == 0 then
    error("bodyParts must be a non-empty array", 3)
  end

  local result = {}
  local seen = {}
  for index = 1, #options.bodyParts do
    local bodyPart = options.bodyParts[index]
    if not catalog.bodyPartToRegion[bodyPart] then
      error("unknown body part: " .. tostring(bodyPart), 3)
    end
    if seen[bodyPart] then
      error("duplicate body part: " .. bodyPart, 3)
    end
    seen[bodyPart] = true
    result[index] = bodyPart
  end
  return result, "custom"
end

local function concreteBoolean(value, name)
  if value == nil then
    return false
  end
  if type(value) ~= "boolean" then
    error(name .. " must be a boolean", 3)
  end
  return value
end

local function normalizeCustomInjury(injury, region)
  if type(injury) ~= "table" then
    error("injury must be a table", 3)
  end
  if type(injury.name) ~= "string" or injury.name == "" then
    error("injury.name must be a non-empty string", 3)
  end
  if injury.severity ~= nil and (type(injury.severity) ~= "string" or injury.severity == "") then
    error("injury.severity must be a non-empty string", 3)
  end
  if injury.source ~= nil and (type(injury.source) ~= "string" or injury.source == "") then
    error("injury.source must be a non-empty string", 3)
  end

  local shellshocked = injury.isShellshocked
  if shellshocked == nil then
    shellshocked = injury.isShellShocked
  end
  shellshocked = concreteBoolean(shellshocked, "injury.isShellshocked")

  local severity = injury.severity or "custom"
  local category = injury.category or medical.inferCategory(injury.name)
  local isBleeding = concreteBoolean(injury.isBleeding, "injury.isBleeding")
  local isInPain = concreteBoolean(injury.isInPain, "injury.isInPain")
  local result = {
    name = injury.name,
    severity = severity,
    region = region,
    source = injury.source or "custom",
    isFatal = concreteBoolean(injury.isFatal, "injury.isFatal"),
    isBleeding = isBleeding,
    isShellshocked = shellshocked,
    isShellShocked = shellshocked,
    isInPain = isInPain,
    category = category,
    mechanism = injury.mechanism,
    mechanisms = clone(injury.mechanisms or medical.inferMechanisms(injury.name, category)),
    painScore = boundedNumber(
      injury.painScore,
      "injury.painScore",
      isInPain and medical.defaultFor(severity, "painScore") or 0,
      0,
      10
    ),
    bleedingRate = boundedNumber(
      injury.bleedingRate,
      "injury.bleedingRate",
      isBleeding and medical.defaultFor(severity, "bleedingRate") or 0,
      0
    ),
    bleedingType = injury.bleedingType or defaultBleedingType(category, isBleeding),
    bleedingControl = boundedNumber(injury.bleedingControl, "injury.bleedingControl", 0, 0, 1),
    functionLoss = boundedNumber(
      injury.functionLoss,
      "injury.functionLoss",
      medical.defaultFor(severity, "functionLoss"),
      0,
      1
    ),
    consciousnessImpact = boundedNumber(
      injury.consciousnessImpact,
      "injury.consciousnessImpact",
      medical.defaultFor(severity, "consciousnessImpact"),
      0,
      1
    ),
    respiratoryImpact = boundedNumber(
      injury.respiratoryImpact,
      "injury.respiratoryImpact",
      medical.defaultFor(severity, "respiratoryImpact"),
      0,
      1
    ),
    airwayRisk = boundedNumber(injury.airwayRisk, "injury.airwayRisk", 0, 0, 1),
    infectionRisk = boundedNumber(
      injury.infectionRisk,
      "injury.infectionRisk",
      medical.defaultFor(severity, "infectionRisk"),
      0,
      1
    ),
    recoveryMinutes = boundedNumber(
      injury.recoveryMinutes,
      "injury.recoveryMinutes",
      medical.defaultFor(severity, "recoveryMinutes"),
      0
    ),
    elapsedMinutes = boundedNumber(injury.elapsedMinutes, "injury.elapsedMinutes", 0, 0),
    isStabilized = injury.isStabilized == true,
    treatments = clone(injury.treatments or {}),
  }
  if injury.tissues ~= nil then
    if type(injury.tissues) ~= "table" then
      error("injury.tissues must be a table", 3)
    end
    result.tissues = clone(injury.tissues)
  end
  if injury.metadata ~= nil then
    if type(injury.metadata) ~= "table" then
      error("injury.metadata must be a table", 3)
    end
    result.metadata = clone(injury.metadata)
  end

  -- Treatment and trauma state, kept so that snapshots restore exactly.
  result.painRelief = boundedNumber(injury.painRelief, "injury.painRelief", nil, -10, 10)
  result.respiratoryRecovery =
    boundedNumber(injury.respiratoryRecovery, "injury.respiratoryRecovery", nil, 0, 1)
  result.airwayRecovery = boundedNumber(injury.airwayRecovery, "injury.airwayRecovery", nil, 0, 1)
  result.traumaIntensity =
    boundedNumber(injury.traumaIntensity, "injury.traumaIntensity", nil, 0, 1)
  result.protectionMitigation =
    boundedNumber(injury.protectionMitigation, "injury.protectionMitigation", nil, 0, 1)
  if injury.hemostasisHalfLifeMinutes ~= nil and injury.hemostasisHalfLifeMinutes ~= false then
    boundedNumber(injury.hemostasisHalfLifeMinutes, "injury.hemostasisHalfLifeMinutes", nil, 0)
    if injury.hemostasisHalfLifeMinutes <= 0 then
      error("injury.hemostasisHalfLifeMinutes must be greater than zero or false", 3)
    end
  end
  result.hemostasisHalfLifeMinutes = injury.hemostasisHalfLifeMinutes
  return result
end

local function methodArguments(self, first, second, third)
  if first == self then
    return second, third
  end
  return first, second
end

local function methodArgument(self, first, second)
  if first == self then
    return second
  end
  return first
end

local function inlineText(value)
  return (tostring(value):gsub("[%c]+", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function humanizeIdentifier(value)
  local text = inlineText(value):gsub("(%l)(%u)", "%1 %2")
  return (text:gsub("^%l", string.upper))
end

local function padRight(value, width)
  value = tostring(value)
  if #value >= width then
    return value
  end
  return value .. string.rep(" ", width - #value)
end

local function padCenter(value, width)
  value = tostring(value)
  if #value >= width then
    return value
  end
  local left = math.floor((width - #value) / 2)
  return string.rep(" ", left) .. value .. string.rep(" ", width - #value - left)
end

local function truncate(value, width)
  value = tostring(value):gsub("[%c]+", " ")
  if #value <= width then
    return value
  end
  if width <= 3 then
    return value:sub(1, width)
  end
  return value:sub(1, width - 3) .. "..."
end

local function wrapText(value, width)
  local text = inlineText(value)
  local lines = {}
  while #text > width do
    local breakAt = width
    for index = width, 1, -1 do
      if text:sub(index, index) == " " then
        breakAt = index - 1
        break
      end
    end
    if breakAt < 1 then
      breakAt = width
    end
    lines[#lines + 1] = text:sub(1, breakAt)
    text = text:sub(breakAt + 1):gsub("^%s+", "")
  end
  lines[#lines + 1] = text
  return lines
end

local function reportWidth(value)
  if value == nil then
    return 100
  end
  if type(value) ~= "number" or value ~= math.floor(value) or value < 72 or value > 160 then
    error("report width must be an integer between 72 and 160", 3)
  end
  return value
end

local function boxRule(width, character)
  return "+" .. string.rep(character or "-", width - 2) .. "+"
end

local function boxLine(value, width, alignment)
  local innerWidth = width - 4
  value = truncate(value or "", innerWidth)
  if alignment == "center" then
    value = padCenter(value, innerWidth)
  else
    value = padRight(value, innerWidth)
  end
  return "| " .. value .. " |"
end

local function boxWrappedLines(value, width)
  local result = {}
  local lines = wrapText(value, width - 4)
  for index = 1, #lines do
    result[#result + 1] = boxLine(lines[index], width)
  end
  return result
end

local function tableRule(widths, character)
  local parts = {}
  for index = 1, #widths do
    parts[index] = string.rep(character or "-", widths[index] + 2)
  end
  return "+" .. table.concat(parts, "+") .. "+"
end

local function tableLine(values, widths)
  local cells = {}
  for index = 1, #widths do
    cells[index] = " "
      .. padRight(truncate(values[index] or "", widths[index]), widths[index])
      .. " "
  end
  return "|" .. table.concat(cells, "|") .. "|"
end

local function reportPriority(summary, isAlive)
  if not isAlive then
    return "DECEASED"
  end
  if summary.physiologyStatus == "critical" then
    return "CRITICAL"
  end
  if summary.physiologyStatus == "serious" then
    return "URGENT"
  end
  if summary.fatal > 0 or (summary.bySeverity.critical or 0) > 0 then
    return "CRITICAL"
  end
  if (summary.bySeverity.severe or 0) > 0 or summary.bleeding > 0 or summary.shellshocked > 0 then
    return "URGENT"
  end
  if (summary.bySeverity.moderate or 0) > 0 or summary.painful > 0 then
    return "ATTENTION"
  end
  if summary.totalInjuries > 0 then
    return "MINOR"
  end
  return "CLEAR"
end

local function assessmentText(priority, summary, causeOfDeath)
  local injuryWord = summary.totalInjuries == 1 and "injury" or "injuries"
  if priority == "DECEASED" then
    return "Subject is deceased. Recorded cause of death: " .. inlineText(causeOfDeath) .. "."
  elseif priority == "CRITICAL" then
    return "Critical trauma is present across "
      .. summary.totalInjuries
      .. " recorded "
      .. injuryWord
      .. ". Immediate intervention is required."
  elseif priority == "URGENT" then
    return "Serious clinical indicators are present across "
      .. summary.totalInjuries
      .. " recorded "
      .. injuryWord
      .. ". Prompt treatment is recommended."
  elseif priority == "ATTENTION" then
    return summary.totalInjuries
      .. " non-critical "
      .. injuryWord
      .. (summary.totalInjuries == 1 and " requires" or " require")
      .. " assessment, treatment, and continued observation."
  elseif priority == "MINOR" then
    return summary.totalInjuries
      .. " minor "
      .. injuryWord
      .. " recorded. Monitor the subject for any change in condition."
  end
  return "No injuries or adverse clinical indicators are currently recorded."
end

local function clamp(value, minimum, maximum)
  return math.max(minimum, math.min(maximum, value))
end

local function round(value, precision)
  if precision == nil or precision == 0 then
    -- math.floor keeps whole values as integers on Lua 5.3 and newer.
    return math.floor(value + 0.5)
  end
  local multiplier = 10 ^ precision
  return math.floor(value * multiplier + 0.5) / multiplier
end

-- Formats report numbers identically on every Lua runtime: "72", "12.5", "0".
local function formatNumber(value)
  if value == math.floor(value) then
    return string.format("%.0f", value)
  end
  local text = string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "")
  return text
end

local function createBaselinePhysiology(options)
  options = expectTable(options, "physiology")
  local baseline = {}
  for key, default in pairs(medical.baselinePhysiology) do
    baseline[key] = boundedNumber(options[key], "physiology." .. key, default, 0)
  end
  if baseline.bloodVolumeMl <= 0 then
    error("physiology.bloodVolumeMl must be greater than zero", 3)
  end
  return baseline
end

local function historyLimitOption(value)
  if value == nil then
    return DEFAULT_HISTORY_LIMIT
  end
  if value == false then
    return false
  end
  if type(value) ~= "number" or value < 1 or value ~= math.floor(value) then
    error("historyLimit must be a positive integer or false", 3)
  end
  return value
end

local function hasTreatment(injury, treatmentId)
  local treatments = injury.treatments or {}
  for index = 1, #treatments do
    if treatments[index].id == treatmentId then
      return true
    end
  end
  return false
end

local function hemostasisHalfLife(injury)
  local override = injury.hemostasisHalfLifeMinutes
  if override == false then
    return nil
  elseif override ~= nil then
    return override
  end
  local byType = medical.naturalHemostasis[injury.bleedingType]
    or medical.naturalHemostasis.external
  return byType[injury.severity]
end

-- Untreated bleeding that can clot slows exponentially from the moment of injury.
local function naturalBleedingFactor(injury, elapsedMinutes)
  local halfLife = hemostasisHalfLife(injury)
  if not halfLife then
    return 1
  end
  return math.exp(-math.log(2) * elapsedMinutes / halfLife)
end

local function currentBleedingRate(injury)
  if not injury.isBleeding then
    return 0
  end
  return (injury.bleedingRate or 0)
    * (1 - (injury.bleedingControl or 0))
    * naturalBleedingFactor(injury, injury.elapsedMinutes or 0)
end

-- Exact blood loss between two injury ages, so one long step equals many short ones.
local function bleedingLossBetween(injury, startMinutes, minutes)
  if not injury.isBleeding then
    return 0
  end
  local rate = (injury.bleedingRate or 0) * (1 - (injury.bleedingControl or 0))
  local halfLife = hemostasisHalfLife(injury)
  if not halfLife then
    return rate * minutes
  end
  local decay = math.log(2) / halfLife
  return rate
    * (math.exp(-decay * startMinutes) - math.exp(-decay * (startMinutes + minutes)))
    / decay
end

function M.getHumanBody(options)
  options = expectTable(options, "options")
  local bodyParts, profile = normalizeBodyParts(options)
  local bodyRng
  if options.rng ~= nil then
    bodyRng = asRng(options.rng)
  elseif options.seed ~= nil then
    bodyRng = M.newRandom(options.seed)
  else
    bodyRng = M.newRandom(defaultRng:integer(1, RNG_MODULUS - 1))
  end

  local baselinePhysiology = createBaselinePhysiology(options.physiology)
  local humanBody = {
    isAlive = true,
    causeOfDeath = "n/a",
    causesOfDeath = {},
    profile = profile,
    bodyParts = copyArray(bodyParts),
    injuryChance = probability(options.injuryChance, "injuryChance", 0.25),
    body = {},
    injuries = {},
    rng = bodyRng,
    clockMinutes = 0,
    history = {},
    historyLimit = historyLimitOption(options.historyLimit),
    traumaEvents = {},
    protection = {},
    support = {
      oxygenSupport = 0,
      painRelief = 0,
      volumeSupport = 0,
      airwayRecovery = 0,
      treatments = {},
    },
    physiology = {
      baseline = baselinePhysiology,
      bloodLossMl = 0,
      apneaMinutes = 0,
    },
    functionalStatus = {},
  }

  local callbacks = {
    onInjury = options.onInjury,
    onDeath = options.onDeath,
    onHeal = options.onHeal,
    onTreatment = options.onTreatment,
    onProgress = options.onProgress,
    onTrauma = options.onTrauma,
  }
  local nextInjuryId = 0
  local usedInjuryIds = {}

  local function activeBodyPart(bodyPart)
    if not humanBody.injuries[bodyPart] then
      error("body part is not present on this body: " .. tostring(bodyPart), 3)
    end
    return catalog.bodyPartToRegion[bodyPart]
  end

  local function addHistory(eventType, details)
    local last = humanBody.history[#humanBody.history]
    local entry = {
      id = last and last.id + 1 or 1,
      timeMinutes = humanBody.clockMinutes,
      type = eventType,
      details = clone(details or {}),
    }
    humanBody.history[#humanBody.history + 1] = entry
    local limit = humanBody.historyLimit
    if limit then
      while #humanBody.history > limit do
        table.remove(humanBody.history, 1)
      end
    end
    return entry
  end

  -- Recomputes active subject-level support from the treatment log and the clock.
  local function refreshSupport()
    local support = humanBody.support
    local now = humanBody.clockMinutes
    local oxygenSupport, painRelief, airwayRecovery, volumeSupport = 0, 0, 0, 0
    local active = {}
    local entries = support.treatments or {}
    for index = 1, #entries do
      local entry = entries[index]
      local definition = medical.treatments[entry.id]
      if definition then
        local age = math.max(0, now - (entry.timeMinutes or 0))
        if definition.volumeSupport then
          local amount = entry.amount or definition.volumeSupport
          local halfLife = entry.halfLifeMinutes or definition.volumeHalfLifeMinutes
          local remaining = halfLife and amount * math.exp(-math.log(2) * age / halfLife) or amount
          if remaining >= 1 then
            volumeSupport = volumeSupport + remaining
            active[#active + 1] = entry
          end
        else
          local duration = entry.durationMinutes or definition.durationMinutes
          if duration == nil or age < duration then
            oxygenSupport = math.max(oxygenSupport, definition.oxygenSupport or 0)
            painRelief = math.max(painRelief, definition.painRelief or 0)
            airwayRecovery = math.max(airwayRecovery, definition.airwayRecovery or 0)
            active[#active + 1] = entry
          end
        end
      end
    end
    support.treatments = active
    support.oxygenSupport = oxygenSupport
    support.painRelief = painRelief
    support.airwayRecovery = airwayRecovery
    support.volumeSupport =
      round(math.min(volumeSupport, humanBody.physiology.baseline.bloodVolumeMl * 0.5), 1)
  end

  local function eachInjury(callback)
    for partIndex = 1, #humanBody.bodyParts do
      local bodyPart = humanBody.bodyParts[partIndex]
      local list = humanBody.injuries[bodyPart]
      for injuryIndex = 1, #list do
        callback(list[injuryIndex], bodyPart)
      end
    end
  end

  local function recalculatePhysiology()
    refreshSupport()
    local baseline = humanBody.physiology.baseline
    local isAlive = humanBody.isAlive
    local painTotal = 0
    local maxPain = 0
    local respiratoryImpact = 0
    local airwayRisk = 0
    local consciousnessImpact = 0
    local mobilityRemaining = 1
    local dexterityRemaining = 1
    local overallRemaining = 1
    local activeBleedingRate = 0

    eachInjury(function(injury, bodyPart)
      local pain = math.max(0, (injury.painScore or 0) - (injury.painRelief or 0))
      maxPain = math.max(maxPain, pain)
      painTotal = painTotal + pain * 0.2
      respiratoryImpact = respiratoryImpact
        + math.max(0, (injury.respiratoryImpact or 0) - (injury.respiratoryRecovery or 0))
      airwayRisk =
        math.max(airwayRisk, math.max(0, (injury.airwayRisk or 0) - (injury.airwayRecovery or 0)))
      consciousnessImpact = math.max(consciousnessImpact, injury.consciousnessImpact or 0)
      activeBleedingRate = activeBleedingRate + currentBleedingRate(injury)

      local loss = clamp(injury.functionLoss or 0, 0, 1)
      overallRemaining = overallRemaining * (1 - loss * 0.45)
      local region = catalog.bodyPartToRegion[bodyPart]
      if region == "leg" or region == "foot" or region == "pelvis" then
        mobilityRemaining = mobilityRemaining * (1 - loss)
      elseif region == "torso" or region == "neck" then
        mobilityRemaining = mobilityRemaining * (1 - loss * 0.5)
      end
      if region == "arm" or region == "hand" or region == "shoulder" then
        dexterityRemaining = dexterityRemaining * (1 - loss)
      elseif region == "neck" then
        dexterityRemaining = dexterityRemaining * (1 - loss * 0.35)
      end
    end)

    local effectiveBloodVolume = clamp(
      baseline.bloodVolumeMl - humanBody.physiology.bloodLossMl + humanBody.support.volumeSupport,
      0,
      baseline.bloodVolumeMl * 1.1
    )
    local bloodLossRatio = clamp(humanBody.physiology.bloodLossMl / baseline.bloodVolumeMl, 0, 1)
    local circulatoryDeficitRatio = clamp(
      (humanBody.physiology.bloodLossMl - humanBody.support.volumeSupport * 0.7)
        / baseline.bloodVolumeMl,
      0,
      1
    )
    local painScore = clamp(math.max(maxPain, painTotal) - humanBody.support.painRelief, 0, 10)
    respiratoryImpact = clamp(respiratoryImpact, 0, 1.4)
    airwayRisk = clamp(airwayRisk - humanBody.support.airwayRecovery, 0, 1)

    -- An obstructed airway or overwhelming respiratory injury stops breathing.
    local respiratoryArrest = airwayRisk >= 0.85 or respiratoryImpact >= 1.3

    local heartRate = baseline.heartRate + circulatoryDeficitRatio * 105 + painScore * 1.4
    local systolic = baseline.systolicPressure - circulatoryDeficitRatio * 150
    local diastolic = baseline.diastolicPressure - circulatoryDeficitRatio * 82
    local respiratoryRate = baseline.respiratoryRate
      + respiratoryImpact * 18
      + circulatoryDeficitRatio * 20
    local oxygenSaturation = baseline.oxygenSaturation
      - respiratoryImpact * 28
      - airwayRisk * 32
      + humanBody.support.oxygenSupport
    if respiratoryArrest then
      -- Supplemental oxygen cannot help a subject who is not breathing.
      respiratoryRate = 0
      oxygenSaturation = oxygenSaturation - humanBody.support.oxygenSupport
    end

    local impairment = math.max(
      consciousnessImpact,
      circulatoryDeficitRatio * 1.6,
      respiratoryImpact * 0.6,
      airwayRisk * 0.8
    )
    local consciousness
    if respiratoryArrest or impairment >= 0.78 or oxygenSaturation < 72 or systolic < 50 then
      consciousness = "unresponsive"
    elseif impairment >= 0.52 then
      consciousness = "pain"
    elseif impairment >= 0.28 then
      consciousness = "voice"
    else
      consciousness = "alert"
    end

    local status = "stable"
    if
      respiratoryArrest
      or circulatoryDeficitRatio >= 0.38
      or oxygenSaturation < 75
      or systolic < 60
    then
      status = "critical"
    elseif circulatoryDeficitRatio >= 0.25 or oxygenSaturation < 88 or systolic < 90 then
      status = "serious"
    elseif activeBleedingRate > 0 or painScore >= 5 or overallRemaining < 0.75 then
      status = "guarded"
    end

    if not isAlive then
      -- A deceased subject has no vital signs, perfusion, bleeding, or function.
      heartRate, systolic, diastolic, respiratoryRate, oxygenSaturation = 0, 0, 0, 0, 0
      painScore = 0
      activeBleedingRate = 0
      consciousness = "unresponsive"
      status = "deceased"
      respiratoryArrest = true
    end

    local consciousnessMultiplier = consciousness == "alert" and 1
      or consciousness == "voice" and 0.7
      or consciousness == "pain" and 0.25
      or 0
    humanBody.functionalStatus = {
      mobility = round(clamp(mobilityRemaining * consciousnessMultiplier, 0, 1), 2),
      dexterity = round(clamp(dexterityRemaining * consciousnessMultiplier, 0, 1), 2),
      overall = round(clamp(overallRemaining * consciousnessMultiplier, 0, 1), 2),
      canWalk = mobilityRemaining * consciousnessMultiplier >= 0.55,
      canUseBothHands = dexterityRemaining * consciousnessMultiplier >= 0.65,
      followsCommands = consciousness == "alert" or consciousness == "voice",
    }

    local physiology = humanBody.physiology
    physiology.currentBloodVolumeMl = round(effectiveBloodVolume, 1)
    physiology.bloodLossPercent = round(bloodLossRatio * 100, 1)
    physiology.circulatoryDeficitPercent = round(circulatoryDeficitRatio * 100, 1)
    physiology.activeBleedingRate = round(activeBleedingRate, 2)
    physiology.heartRate = round(clamp(heartRate, 0, 220))
    physiology.systolicPressure = round(clamp(systolic, 0, 240))
    physiology.diastolicPressure = round(clamp(diastolic, 0, 160))
    physiology.respiratoryRate = round(clamp(respiratoryRate, 0, 60))
    physiology.oxygenSaturation = round(clamp(oxygenSaturation, 0, 100))
    physiology.temperatureC = baseline.temperatureC
    physiology.consciousness = consciousness
    physiology.painScore = round(painScore, 1)
    physiology.status = status
    physiology.respiratoryArrest = respiratoryArrest
    if not respiratoryArrest or not isAlive then
      physiology.apneaMinutes = 0
    else
      physiology.apneaMinutes = physiology.apneaMinutes or 0
    end
    if not isAlive then
      physiology.shockIndex = 0
    else
      physiology.shockIndex = systolic > 0 and round(heartRate / systolic, 2) or 99
    end
    return physiology
  end

  local function markDead(cause, record)
    if not humanBody.isAlive then
      return false
    end
    humanBody.isAlive = false
    humanBody.causeOfDeath = cause
    humanBody.causesOfDeath[#humanBody.causesOfDeath + 1] = cause
    addHistory("death", { cause = cause })
    recalculatePhysiology()
    if callbacks.onDeath then
      callbacks.onDeath(humanBody, clone(record or { name = cause, isFatal = true }))
    end
    return true
  end

  local function recordInjury(bodyPart, injury, requestedId)
    if requestedId ~= nil then
      if
        type(requestedId) ~= "number"
        or requestedId < 1
        or requestedId ~= math.floor(requestedId)
      then
        error("injury id must be a positive integer", 3)
      end
      -- Stored as an integer even when a decoder returned a float such as 3.0.
      requestedId = math.floor(requestedId)
      if usedInjuryIds[requestedId] then
        error("duplicate injury id: " .. requestedId, 3)
      end
      nextInjuryId = math.max(nextInjuryId, requestedId)
      injury.id = requestedId
    else
      repeat
        nextInjuryId = nextInjuryId + 1
      until not usedInjuryIds[nextInjuryId]
      injury.id = nextInjuryId
    end
    usedInjuryIds[injury.id] = true
    injury.bodyPart = bodyPart
    humanBody.injuries[bodyPart][#humanBody.injuries[bodyPart] + 1] = injury

    local becameDead = false
    if injury.isFatal then
      humanBody.causesOfDeath[#humanBody.causesOfDeath + 1] = injury.name
      if humanBody.isAlive then
        humanBody.isAlive = false
        humanBody.causeOfDeath = injury.name
        becameDead = true
      end
    end

    addHistory("injury", {
      injuryId = injury.id,
      bodyPart = bodyPart,
      name = injury.name,
      severity = injury.severity,
      mechanism = injury.mechanism,
    })
    if becameDead then
      addHistory("death", { cause = injury.name, injuryId = injury.id })
    end
    recalculatePhysiology()

    if callbacks.onInjury then
      callbacks.onInjury(humanBody, clone(injury))
    end
    if becameDead and callbacks.onDeath then
      callbacks.onDeath(humanBody, clone(injury))
    end
    return injury
  end

  for index = 1, #bodyParts do
    local bodyPart = bodyParts[index]
    local region = catalog.bodyPartToRegion[bodyPart]
    local part = { name = bodyPart, region = region }
    humanBody.injuries[bodyPart] = {}
    humanBody.body[bodyPart] = part
    part.injure = function(first, second)
      local injuryOptions = methodArgument(part, first, second)
      return generateInjury(region, injuryOptions, bodyRng)
    end
  end

  humanBody.setCallbacks = function(first, second)
    local newCallbacks = methodArgument(humanBody, first, second)
    newCallbacks = expectTable(newCallbacks, "callbacks")
    local names = { "onInjury", "onDeath", "onHeal", "onTreatment", "onProgress", "onTrauma" }
    for index = 1, #names do
      local name = names[index]
      if newCallbacks[name] ~= nil and type(newCallbacks[name]) ~= "function" then
        error(name .. " must be a function", 2)
      end
      callbacks[name] = newCallbacks[name]
    end
  end

  humanBody.causeInjury = function(first, second, third)
    local bodyPart, injuryOptions = methodArguments(humanBody, first, second, third)
    injuryOptions = expectTable(injuryOptions, "options")
    local region = activeBodyPart(bodyPart)
    if not humanBody.isAlive and injuryOptions.allowAfterDeath ~= true then
      return nil, "subject is dead"
    end
    return recordInjury(bodyPart, generateInjury(region, injuryOptions, bodyRng))
  end

  humanBody.causeInjuries = function(first, second)
    local injuryOptions = methodArgument(humanBody, first, second)
    injuryOptions = expectTable(injuryOptions, "options")
    if not humanBody.isAlive and injuryOptions.allowAfterDeath ~= true then
      return {}, false
    end

    local selectedParts = injuryOptions.bodyParts or humanBody.bodyParts
    if type(selectedParts) ~= "table" then
      error("bodyParts must be an array", 2)
    end
    local chance = probability(injuryOptions.injuryChance, "injuryChance", humanBody.injuryChance)
    local maxInjuries = injuryOptions.maxInjuries or #selectedParts
    if
      type(maxInjuries) ~= "number"
      or maxInjuries < 0
      or maxInjuries ~= math.floor(maxInjuries)
    then
      error("maxInjuries must be a non-negative integer", 2)
    end

    local rng = asRng(injuryOptions.rng, bodyRng)
    local recorded = {}
    local anyFatal = false
    for index = 1, #selectedParts do
      if #recorded >= maxInjuries then
        break
      end
      local bodyPart = selectedParts[index]
      local region = activeBodyPart(bodyPart)
      if nextRandom(rng) < chance then
        local injury = recordInjury(bodyPart, generateInjury(region, injuryOptions, rng))
        recorded[#recorded + 1] = injury
        if injury.isFatal then
          anyFatal = true
          if injuryOptions.stopOnFatal == true then
            break
          end
        end
      end
    end
    return recorded, anyFatal
  end

  humanBody.applyInjury = function(first, second, third, fourth)
    local bodyPart, injury = methodArguments(humanBody, first, second, third)
    local applyOptions
    if first == humanBody then
      applyOptions = fourth
    else
      applyOptions = third
    end
    applyOptions = expectTable(applyOptions, "options")
    local region = activeBodyPart(bodyPart)
    if not humanBody.isAlive and applyOptions.allowAfterDeath ~= true then
      return nil, "subject is dead"
    end
    return recordInjury(bodyPart, normalizeCustomInjury(injury, region), applyOptions.id)
  end

  humanBody.setProtection = function(first, second, third)
    local bodyPart, protection = methodArguments(humanBody, first, second, third)
    activeBodyPart(bodyPart)
    protection = expectTable(protection, "protection")
    local normalized = {}
    for mechanism, mitigation in pairs(protection) do
      if mechanism ~= "all" and not medical.mechanisms[mechanism] then
        error("unknown trauma mechanism in protection: " .. tostring(mechanism), 2)
      end
      normalized[mechanism] =
        boundedNumber(mitigation, "protection." .. tostring(mechanism), nil, 0, 1)
    end
    humanBody.protection[bodyPart] = normalized
    addHistory("protection", { bodyPart = bodyPart, protection = normalized })
    return clone(normalized)
  end

  humanBody.getProtection = function(first, second)
    local bodyPart = methodArgument(humanBody, first, second)
    if bodyPart == nil then
      return clone(humanBody.protection)
    end
    activeBodyPart(bodyPart)
    return clone(humanBody.protection[bodyPart] or {})
  end

  local function severityForTrauma(intensity, mechanism, rng)
    local bias = medical.mechanisms[mechanism].severityBias or 0
    local score = clamp(intensity + bias + (nextRandom(rng) - 0.5) * 0.34, 0, 1)
    if score < 0.24 then
      return "minor"
    elseif score < 0.5 then
      return "moderate"
    elseif score < 0.76 then
      return "severe"
    end
    return "critical"
  end

  local function selectTraumaPart(parts, mechanism, rng)
    local definition = medical.mechanisms[mechanism]
    local total = 0
    for index = 1, #parts do
      local region = activeBodyPart(parts[index])
      total = total + (definition.regionWeights[region] or 1)
    end
    local roll = nextRandom(rng) * total
    local upper = 0
    for index = 1, #parts do
      local region = catalog.bodyPartToRegion[parts[index]]
      upper = upper + (definition.regionWeights[region] or 1)
      if roll < upper then
        return parts[index]
      end
    end
    return parts[#parts]
  end

  humanBody.applyTrauma = function(first, second)
    local traumaOptions = methodArgument(humanBody, first, second)
    traumaOptions = expectTable(traumaOptions, "options")
    local mechanism = traumaOptions.mechanism
    if type(mechanism) ~= "string" or not medical.mechanisms[mechanism] then
      error("options.mechanism must name a supported trauma mechanism", 2)
    end
    if not humanBody.isAlive and traumaOptions.allowAfterDeath ~= true then
      return nil, "subject is dead"
    end

    local intensity = boundedNumber(traumaOptions.intensity, "intensity", 0.5, 0, 1)
    local count = traumaOptions.count or math.max(1, math.floor(1 + intensity * 3))
    if type(count) ~= "number" or count < 0 or count ~= math.floor(count) then
      error("count must be a non-negative integer", 2)
    end
    local parts = traumaOptions.bodyParts or humanBody.bodyParts
    if type(parts) ~= "table" or #parts == 0 then
      error("bodyParts must be a non-empty array", 2)
    end
    for index = 1, #parts do
      activeBodyPart(parts[index])
    end

    local rng = asRng(traumaOptions.rng, bodyRng)
    local event = {
      id = #humanBody.traumaEvents + 1,
      timeMinutes = humanBody.clockMinutes,
      mechanism = mechanism,
      label = medical.mechanisms[mechanism].label,
      intensity = intensity,
      requestedInjuries = count,
      injuries = {},
      prevented = {},
    }

    for _ = 1, count do
      local bodyPart = selectTraumaPart(parts, mechanism, rng)
      local protection = humanBody.protection[bodyPart] or {}
      local mitigation = math.max(protection.all or 0, protection[mechanism] or 0)
      local effectiveIntensity = clamp(intensity * (1 - mitigation), 0, 1)
      if effectiveIntensity < 0.07 then
        event.prevented[#event.prevented + 1] = {
          bodyPart = bodyPart,
          mitigation = mitigation,
        }
      else
        local severity = traumaOptions.severity
          or severityForTrauma(effectiveIntensity, mechanism, rng)
        local generationOptions = {
          mechanism = mechanism,
          severity = severity,
          allowFatal = traumaOptions.allowFatal,
          rng = rng,
        }
        local injury
        if traumaOptions.severity then
          injury = generateInjury(activeBodyPart(bodyPart), generationOptions, rng)
        else
          local succeeded
          succeeded, injury =
            pcall(generateInjury, activeBodyPart(bodyPart), generationOptions, rng)
          if not succeeded then
            generationOptions.severity = nil
            injury = generateInjury(activeBodyPart(bodyPart), generationOptions, rng)
          end
        end
        injury.traumaIntensity = effectiveIntensity
        injury.protectionMitigation = mitigation
        local record = recordInjury(bodyPart, injury)
        event.injuries[#event.injuries + 1] = clone(record)
      end
    end

    humanBody.traumaEvents[#humanBody.traumaEvents + 1] = clone(event)
    addHistory("trauma", {
      traumaEventId = event.id,
      mechanism = mechanism,
      intensity = intensity,
      injuryCount = #event.injuries,
      preventedCount = #event.prevented,
    })
    if callbacks.onTrauma then
      callbacks.onTrauma(humanBody, clone(event))
    end
    return clone(event)
  end

  humanBody.getTraumaEvents = function()
    return clone(humanBody.traumaEvents)
  end

  humanBody.getPhysiology = function()
    recalculatePhysiology()
    return clone(humanBody.physiology)
  end

  humanBody.getFunctionalStatus = function()
    recalculatePhysiology()
    return clone(humanBody.functionalStatus)
  end

  humanBody.getHistory = function(first, second)
    local historyOptions = methodArgument(humanBody, first, second)
    historyOptions = expectTable(historyOptions, "options")
    local sinceMinutes = historyOptions.sinceMinutes
    if sinceMinutes ~= nil and (type(sinceMinutes) ~= "number" or sinceMinutes < 0) then
      error("sinceMinutes must be a non-negative number", 2)
    end
    local limit = historyOptions.limit
    if limit ~= nil and (type(limit) ~= "number" or limit < 0 or limit ~= math.floor(limit)) then
      error("limit must be a non-negative integer", 2)
    end

    local newestFirst = {}
    local history = humanBody.history
    for index = #history, 1, -1 do
      if limit ~= nil and #newestFirst >= limit then
        break
      end
      local entry = history[index]
      if
        (historyOptions.type == nil or entry.type == historyOptions.type)
        and (sinceMinutes == nil or entry.timeMinutes >= sinceMinutes)
      then
        newestFirst[#newestFirst + 1] = entry
      end
    end

    local result = {}
    for index = #newestFirst, 1, -1 do
      result[#result + 1] = clone(newestFirst[index])
    end
    return result
  end

  humanBody.getInjuries = function(first, second)
    local bodyPart = methodArgument(humanBody, first, second)
    if bodyPart == nil then
      return clone(humanBody.injuries)
    end
    activeBodyPart(bodyPart)
    return clone(humanBody.injuries[bodyPart])
  end

  humanBody.getInjuryById = function(first, second)
    local injuryId = methodArgument(humanBody, first, second)
    if type(injuryId) ~= "number" or injuryId < 1 or injuryId ~= math.floor(injuryId) then
      error("injury id must be a positive integer", 2)
    end
    local result
    eachInjury(function(injury)
      if injury.id == injuryId then
        result = injury
      end
    end)
    return result and clone(result) or nil
  end

  humanBody.findInjuries = function(first, second)
    local filter = methodArgument(humanBody, first, second)
    filter = expectTable(filter, "filter")
    if filter.bodyPart ~= nil then
      activeBodyPart(filter.bodyPart)
    end
    local matches = {}
    eachInjury(function(injury)
      if
        (filter.bodyPart == nil or injury.bodyPart == filter.bodyPart)
        and (filter.severity == nil or severityMatches(filter.severity, injury.severity))
        and (filter.category == nil or injury.category == filter.category)
        and (filter.mechanism == nil or injury.mechanism == filter.mechanism)
        and (filter.isBleeding == nil or injury.isBleeding == filter.isBleeding)
        and (filter.isFatal == nil or injury.isFatal == filter.isFatal)
        and (filter.isStabilized == nil or injury.isStabilized == filter.isStabilized)
      then
        matches[#matches + 1] = clone(injury)
      end
    end)
    return matches
  end

  local musculoskeletalCategories = {
    fracture = true,
    dislocation = true,
    sprain = true,
    crush = true,
    tendon = true,
  }

  local function treatmentApplies(definition, injury)
    if definition.requires == nil then
      return true
    elseif definition.requires == "bleeding" then
      return injury.isBleeding
        and injury.bleedingType ~= "internal"
        and (injury.bleedingRate or 0) > 0
    elseif definition.requires == "internal_bleeding" then
      return injury.isBleeding
        and injury.bleedingType == "internal"
        and (injury.bleedingRate or 0) > 0
    elseif definition.requires == "extremity_bleeding" then
      return injury.isBleeding
        and injury.bleedingType ~= "internal"
        and (injury.bleedingRate or 0) > 0
        and medical.tourniquetRegions[injury.region] == true
    elseif definition.requires == "musculoskeletal" then
      return musculoskeletalCategories[injury.category] == true
    elseif definition.requires == "chest_wound" then
      return injury.region == "torso"
        and (injury.category == "penetrating" or injury.category == "ballistic")
    elseif definition.requires == "burn" then
      return injury.category == "burn"
        or injury.category == "chemical"
        or injury.category == "electrical"
    elseif definition.requires == "chemical" then
      return injury.category == "chemical"
    end
    return false
  end

  local function findTreatmentTargets(target)
    local matches = {}
    if type(target) == "number" then
      eachInjury(function(injury)
        if injury.id == target then
          matches[#matches + 1] = injury
        end
      end)
    elseif type(target) == "string" then
      activeBodyPart(target)
      local list = humanBody.injuries[target]
      for index = 1, #list do
        matches[#matches + 1] = list[index]
      end
    elseif type(target) == "function" then
      eachInjury(function(injury)
        if target(clone(injury)) == true then
          matches[#matches + 1] = injury
        end
      end)
    elseif target ~= nil then
      error("treatment target must be an injury id, body part, predicate, or nil", 3)
    end
    return matches
  end

  local stabilizingTreatments = {
    splint = true,
    chest_seal = true,
    burn_dressing = true,
    decontamination = true,
  }

  humanBody.applyTreatment = function(first, second, third, fourth)
    local treatmentId, target, treatmentOptions
    if first == humanBody then
      treatmentId, target, treatmentOptions = second, third, fourth
    else
      treatmentId, target, treatmentOptions = first, second, third
    end
    treatmentOptions = expectTable(treatmentOptions, "options")
    local definition = medical.treatments[treatmentId]
    if not definition then
      error("unknown treatment: " .. tostring(treatmentId), 2)
    end

    local result = {
      treatment = treatmentId,
      label = definition.label,
      timeMinutes = humanBody.clockMinutes,
      applied = false,
      targetIds = {},
    }
    if not humanBody.isAlive and treatmentOptions.allowAfterDeath ~= true then
      result.reason = "subject is dead"
      return result
    end

    if definition.scope == "subject" then
      if target ~= nil then
        error("subject treatment does not accept an injury target", 2)
      end
      refreshSupport()
      local entry = { id = treatmentId, timeMinutes = humanBody.clockMinutes }
      if definition.volumeSupport then
        local capacity = humanBody.physiology.baseline.bloodVolumeMl * 0.5
        local amount = boundedNumber(
          treatmentOptions.amount,
          "options.amount",
          definition.volumeSupport,
          0,
          capacity
        )
        amount = math.min(amount, capacity - humanBody.support.volumeSupport)
        if amount <= 0 then
          result.reason = "volume support limit reached"
          return result
        end
        entry.amount = amount
        entry.halfLifeMinutes = definition.volumeHalfLifeMinutes
        result.amount = amount
      else
        entry.durationMinutes = boundedNumber(
          treatmentOptions.durationMinutes,
          "options.durationMinutes",
          definition.durationMinutes,
          0
        )
        result.durationMinutes = entry.durationMinutes
      end
      humanBody.support.treatments[#humanBody.support.treatments + 1] = entry
      result.applied = true
    else
      if target == nil then
        error("injury treatment requires an injury id, body part, or predicate", 2)
      end
      local targets = findTreatmentTargets(target)
      local alreadyApplied = 0
      for index = 1, #targets do
        local injury = targets[index]
        if treatmentApplies(definition, injury) then
          if hasTreatment(injury, treatmentId) then
            -- Repeating a treatment on the same injury has no further effect.
            alreadyApplied = alreadyApplied + 1
          else
            if definition.bleedingControl then
              injury.bleedingControl = 1
                - (1 - (injury.bleedingControl or 0)) * (1 - definition.bleedingControl)
            end
            injury.painRelief = (injury.painRelief or 0)
              + (definition.painRelief or 0)
              - (definition.painDelta or 0)
            injury.respiratoryRecovery =
              math.max(injury.respiratoryRecovery or 0, definition.respiratoryRecovery or 0)
            injury.airwayRecovery =
              math.max(injury.airwayRecovery or 0, definition.airwayRecovery or 0)
            injury.functionLoss =
              math.max(0, (injury.functionLoss or 0) - (definition.functionRecovery or 0))
            injury.infectionRisk =
              math.max(0, (injury.infectionRisk or 0) - (definition.infectionReduction or 0))
            injury.treatments[#injury.treatments + 1] = {
              id = treatmentId,
              timeMinutes = humanBody.clockMinutes,
            }
            -- Stabilization is never undone by a later, weaker treatment.
            injury.isStabilized = injury.isStabilized == true
              or (injury.bleedingControl or 0) >= 0.75
              or stabilizingTreatments[treatmentId] == true
            result.targetIds[#result.targetIds + 1] = injury.id
          end
        end
      end
      result.applied = #result.targetIds > 0
      if not result.applied then
        if #targets == 0 then
          result.reason = "target not found"
        elseif alreadyApplied > 0 then
          result.reason = "already applied"
        else
          result.reason = "treatment is not applicable"
        end
      end
    end

    if result.applied then
      addHistory("treatment", result)
      recalculatePhysiology()
      if callbacks.onTreatment then
        callbacks.onTreatment(humanBody, clone(result))
      end
    end
    return clone(result)
  end

  -- Bleeding-control options in escalation order for each kind of wound.
  local function bleedingTreatmentPlan(injury)
    local severe = (medical.severityOrder[injury.severity] or 0) >= 3
    if injury.bleedingType == "internal" then
      return { "surgical_control" }, "Uncontrolled internal bleeding"
    elseif medical.tourniquetRegions[injury.region] and severe then
      return { "tourniquet", "wound_packing", "pressure_bandage" },
        "Severe uncontrolled limb bleeding"
    elseif injury.category == "penetrating" or injury.category == "ballistic" then
      return { "wound_packing", "pressure_bandage", "direct_pressure" }, "Deep bleeding wound"
    elseif injury.region == "shoulder" and severe then
      return { "wound_packing", "pressure_bandage" }, "Severe junctional bleeding"
    end
    return { "direct_pressure", "pressure_bandage", "wound_packing" },
      "Uncontrolled external bleeding"
  end

  humanBody.getTreatmentRecommendations = function()
    recalculatePhysiology()
    local recommendations = {}
    if not humanBody.isAlive then
      return recommendations
    end
    local seen = {}
    local function recommend(treatment, injury, priority, reason)
      local key = treatment .. ":" .. tostring(injury and injury.id or "subject")
      if not seen[key] then
        seen[key] = true
        recommendations[#recommendations + 1] = {
          treatment = treatment,
          label = medical.treatments[treatment].label,
          injuryId = injury and injury.id or nil,
          bodyPart = injury and injury.bodyPart or nil,
          priority = priority,
          reason = reason,
        }
      end
    end
    local function recommendOnce(treatment, injury, priority, reason)
      if
        treatmentApplies(medical.treatments[treatment], injury)
        and not hasTreatment(injury, treatment)
      then
        recommend(treatment, injury, priority, reason)
        return true
      end
      return false
    end

    eachInjury(function(injury)
      if
        injury.isBleeding
        and (injury.bleedingControl or 0) < 0.9
        and currentBleedingRate(injury) >= medical.bleedingStopThreshold
      then
        local plan, reason = bleedingTreatmentPlan(injury)
        for index = 1, #plan do
          if recommendOnce(plan[index], injury, 1, reason) then
            break
          end
        end
      end
      recommendOnce("chest_seal", injury, 1, "Penetrating chest injury")
      recommendOnce("decontamination", injury, 1, "Ongoing chemical exposure")
      recommendOnce("splint", injury, 2, "Unstable musculoskeletal injury")
      recommendOnce("burn_dressing", injury, 2, "Unprotected burn injury")
    end)

    local physiology = humanBody.physiology
    if physiology.respiratoryArrest then
      recommend("airway_positioning", nil, 1, "Not breathing")
    elseif physiology.consciousness ~= "alert" and humanBody.support.airwayRecovery == 0 then
      recommend("airway_positioning", nil, 1, "Altered simulated consciousness")
    end
    if physiology.oxygenSaturation < 92 and humanBody.support.oxygenSupport < 8 then
      recommend("oxygen", nil, 1, "Low simulated oxygen saturation")
    end
    if physiology.painScore >= 5 and humanBody.support.painRelief == 0 then
      recommend("analgesia", nil, 3, "High simulated pain score")
    end
    if physiology.circulatoryDeficitPercent >= 10 then
      recommend("iv_fluids", nil, 2, "Reduced simulated circulating volume")
    end

    table.sort(recommendations, function(left, right)
      if left.priority == right.priority then
        return (left.injuryId or 0) < (right.injuryId or 0)
      end
      return left.priority < right.priority
    end)
    return recommendations
  end

  humanBody.advanceTime = function(first, second, third)
    local minutes, advanceOptions = methodArguments(humanBody, first, second, third)
    if minutes == nil then
      error("minutes is required", 2)
    end
    minutes = boundedNumber(minutes, "minutes", nil, 0)
    advanceOptions = expectTable(advanceOptions, "options")
    if minutes == 0 then
      return {
        minutes = 0,
        timeMinutes = humanBody.clockMinutes,
        bloodLossMl = 0,
        physiology = humanBody.getPhysiology(),
        died = false,
      }
    end

    local bloodLoss = 0
    local wasApneic = humanBody.isAlive and humanBody.physiology.respiratoryArrest == true
    eachInjury(function(injury)
      local startMinutes = injury.elapsedMinutes or 0
      if humanBody.isAlive then
        bloodLoss = bloodLoss + bleedingLossBetween(injury, startMinutes, minutes)
      end
      injury.elapsedMinutes = startMinutes + minutes
    end)
    humanBody.clockMinutes = humanBody.clockMinutes + minutes
    humanBody.physiology.bloodLossMl = clamp(
      humanBody.physiology.bloodLossMl + bloodLoss,
      0,
      humanBody.physiology.baseline.bloodVolumeMl
    )

    local stoppedBleeding = {}
    if humanBody.isAlive then
      eachInjury(function(injury, bodyPart)
        if injury.isBleeding and currentBleedingRate(injury) < medical.bleedingStopThreshold then
          injury.isBleeding = false
          stoppedBleeding[#stoppedBleeding + 1] = injury.id
          addHistory("hemostasis", {
            injuryId = injury.id,
            bodyPart = bodyPart,
            name = injury.name,
          })
        end
      end)
    end
    recalculatePhysiology()

    local physiology = humanBody.physiology
    if wasApneic and physiology.respiratoryArrest and humanBody.isAlive then
      physiology.apneaMinutes = (physiology.apneaMinutes or 0) + minutes
    end

    local deathCause
    if advanceOptions.allowDeath ~= false and humanBody.isAlive then
      if physiology.bloodLossPercent >= 50 then
        deathCause = "physiological collapse from blood loss"
      elseif physiology.oxygenSaturation <= 50 then
        deathCause = "physiological collapse from oxygen deprivation"
      elseif physiology.apneaMinutes >= medical.apneaToleranceMinutes then
        deathCause = "physiological collapse from respiratory arrest"
      elseif physiology.systolicPressure <= 35 and physiology.bloodLossPercent >= 35 then
        deathCause = "physiological collapse from shock"
      end
    end
    if deathCause then
      markDead(deathCause)
    end

    local progress = {
      minutes = minutes,
      timeMinutes = humanBody.clockMinutes,
      bloodLossMl = round(bloodLoss, 1),
      bleedingStopped = stoppedBleeding,
      physiology = clone(humanBody.physiology),
      died = deathCause ~= nil,
      causeOfDeath = deathCause,
    }
    addHistory("progress", {
      minutes = minutes,
      bloodLossMl = progress.bloodLossMl,
      status = humanBody.physiology.status,
      died = progress.died,
    })
    if callbacks.onProgress then
      callbacks.onProgress(humanBody, clone(progress))
    end
    return clone(progress)
  end

  humanBody.getTriageAssessment = function()
    recalculatePhysiology()
    local physiology = humanBody.physiology
    local functional = humanBody.functionalStatus
    local result = {
      timeMinutes = humanBody.clockMinutes,
      canWalk = functional.canWalk,
      isBreathing = humanBody.isAlive and physiology.respiratoryRate > 0,
      hasPerfusion = physiology.systolicPressure >= 90,
      followsCommands = functional.followsCommands,
      reasons = {},
    }

    if not humanBody.isAlive then
      result.category = "deceased"
      result.color = "black"
      result.priority = 0
      result.reasons[1] = humanBody.causeOfDeath
    elseif not result.isBreathing then
      result.category = "expectant"
      result.color = "black"
      result.priority = 0
      result.reasons[1] = "Not breathing"
    elseif physiology.respiratoryRate > 30 then
      result.category = "immediate"
      result.color = "red"
      result.priority = 1
      result.reasons[1] = "Respiratory rate above simulation threshold"
    elseif not result.hasPerfusion then
      result.category = "immediate"
      result.color = "red"
      result.priority = 1
      result.reasons[1] = "Reduced simulated perfusion"
    elseif not result.followsCommands then
      result.category = "immediate"
      result.color = "red"
      result.priority = 1
      result.reasons[1] = "Does not follow commands"
    elseif not result.canWalk or physiology.status == "serious" then
      result.category = "delayed"
      result.color = "yellow"
      result.priority = 2
      result.reasons[1] = "Injured but does not meet immediate criteria"
    else
      result.category = "minor"
      result.color = "green"
      result.priority = 3
      result.reasons[1] = "Can walk and passes immediate checks"
    end
    return result
  end

  humanBody.getPrognosis = function()
    recalculatePhysiology()
    local triage = humanBody.getTriageAssessment()
    local prognosis = {
      status = humanBody.physiology.status,
      trend = humanBody.physiology.activeBleedingRate > 0 and "deteriorating"
        or "not_deteriorating",
      triage = triage.category,
      requiresAdvancedCare = false,
      estimatedRecoveryMinutes = 0,
      threats = {},
    }
    eachInjury(function(injury)
      local remainingRecovery =
        math.max(0, (injury.recoveryMinutes or 0) - (injury.elapsedMinutes or 0))
      prognosis.estimatedRecoveryMinutes =
        math.max(prognosis.estimatedRecoveryMinutes, remainingRecovery)
      local severityRank = medical.severityOrder[injury.severity] or 0
      if severityRank >= 3 or injury.bleedingType == "internal" then
        prognosis.requiresAdvancedCare = true
      end
      if injury.isBleeding and (injury.bleedingControl or 0) < 0.9 then
        prognosis.threats[#prognosis.threats + 1] = {
          injuryId = injury.id,
          type = "bleeding",
          severity = injury.severity,
        }
      end
      if (injury.respiratoryImpact or 0) - (injury.respiratoryRecovery or 0) >= 0.3 then
        prognosis.threats[#prognosis.threats + 1] = {
          injuryId = injury.id,
          type = "respiratory",
          severity = injury.severity,
        }
      end
      if (injury.consciousnessImpact or 0) >= 0.5 then
        prognosis.threats[#prognosis.threats + 1] = {
          injuryId = injury.id,
          type = "neurological",
          severity = injury.severity,
        }
      end
    end)
    if not humanBody.isAlive then
      prognosis.trend = "deceased"
    elseif #prognosis.threats == 0 and humanBody:getSummary().stabilized > 0 then
      prognosis.trend = "stabilized"
    end
    return prognosis
  end

  humanBody.getGameplayEffects = function()
    recalculatePhysiology()
    local functional = humanBody.functionalStatus
    local physiology = humanBody.physiology
    local consciousnessFactor = physiology.consciousness == "alert" and 1
      or physiology.consciousness == "voice" and 0.7
      or physiology.consciousness == "pain" and 0.25
      or 0
    local stamina = clamp(
      (physiology.oxygenSaturation / 100)
        * (1 - physiology.bloodLossPercent / 100)
        * functional.overall,
      0,
      1
    )
    return {
      movementSpeedMultiplier = functional.mobility,
      aimStabilityMultiplier = round(
        clamp(functional.dexterity * 0.7 + functional.overall * 0.3, 0, 1),
        2
      ),
      meleeEffectivenessMultiplier = round(
        clamp(functional.dexterity * 0.5 + functional.mobility * 0.5, 0, 1),
        2
      ),
      staminaMultiplier = round(stamina, 2),
      perceptionMultiplier = round(consciousnessFactor, 2),
      canSprint = humanBody.isAlive
        and functional.mobility >= 0.65
        and physiology.status ~= "serious"
        and physiology.status ~= "critical",
      canFight = humanBody.isAlive and consciousnessFactor >= 0.7 and functional.overall >= 0.35,
      isConscious = physiology.consciousness ~= "unresponsive" and humanBody.isAlive,
    }
  end

  humanBody.healInjury = function(first, second, third, fourth)
    local bodyPart, selector
    local healAllMatches
    if first == humanBody then
      bodyPart, selector, healAllMatches = second, third, fourth
    else
      bodyPart, selector, healAllMatches = first, second, third
    end
    activeBodyPart(bodyPart)
    if
      type(selector) ~= "number"
      and type(selector) ~= "string"
      and type(selector) ~= "function"
    then
      error("selector must be an injury id, name, or predicate function", 2)
    end

    local list = humanBody.injuries[bodyPart]
    local removed = {}
    for index = #list, 1, -1 do
      local injury = list[index]
      local matches = (type(selector) == "number" and injury.id == selector)
        or (type(selector) == "string" and injury.name == selector)
        or (type(selector) == "function" and selector(clone(injury)) == true)
      if matches then
        table.remove(list, index)
        table.insert(removed, 1, injury)
        addHistory("healing", {
          injuryId = injury.id,
          bodyPart = bodyPart,
          name = injury.name,
        })
        if callbacks.onHeal then
          callbacks.onHeal(humanBody, clone(injury))
        end
        if healAllMatches ~= true then
          break
        end
      end
    end
    recalculatePhysiology()
    return clone(removed)
  end

  humanBody.clearInjuries = function(first, second)
    local bodyPart = methodArgument(humanBody, first, second)
    local removed = {}
    local parts = bodyPart and { bodyPart } or humanBody.bodyParts
    for partIndex = 1, #parts do
      local part = parts[partIndex]
      activeBodyPart(part)
      local list = humanBody.injuries[part]
      for injuryIndex = 1, #list do
        removed[#removed + 1] = list[injuryIndex]
        if callbacks.onHeal then
          callbacks.onHeal(humanBody, clone(list[injuryIndex]))
        end
      end
      humanBody.injuries[part] = {}
    end
    if #removed > 0 then
      addHistory("clear_injuries", { bodyPart = bodyPart, count = #removed })
    end
    recalculatePhysiology()
    return clone(removed)
  end

  humanBody.revive = function(first, second)
    local removeFatalInjuries = methodArgument(humanBody, first, second)
    if removeFatalInjuries == true then
      for index = 1, #humanBody.bodyParts do
        local bodyPart = humanBody.bodyParts[index]
        local list = humanBody.injuries[bodyPart]
        for injuryIndex = #list, 1, -1 do
          if list[injuryIndex].isFatal then
            if callbacks.onHeal then
              callbacks.onHeal(humanBody, clone(list[injuryIndex]))
            end
            table.remove(list, injuryIndex)
          end
        end
      end
    end
    humanBody.isAlive = true
    humanBody.causeOfDeath = "n/a"
    humanBody.causesOfDeath = {}
    humanBody.physiology.apneaMinutes = 0
    addHistory("revive", { removedFatalInjuries = removeFatalInjuries == true })
    recalculatePhysiology()
    return humanBody
  end

  humanBody.reset = function()
    for index = 1, #humanBody.bodyParts do
      humanBody.injuries[humanBody.bodyParts[index]] = {}
    end
    humanBody.isAlive = true
    humanBody.causeOfDeath = "n/a"
    humanBody.causesOfDeath = {}
    humanBody.clockMinutes = 0
    humanBody.history = {}
    humanBody.traumaEvents = {}
    humanBody.support = {
      oxygenSupport = 0,
      painRelief = 0,
      volumeSupport = 0,
      airwayRecovery = 0,
      treatments = {},
    }
    humanBody.physiology.bloodLossMl = 0
    humanBody.physiology.apneaMinutes = 0
    nextInjuryId = 0
    usedInjuryIds = {}
    recalculatePhysiology()
    return humanBody
  end

  humanBody.getSummary = function()
    recalculatePhysiology()
    local summary = {
      isAlive = humanBody.isAlive,
      causeOfDeath = humanBody.causeOfDeath,
      totalInjuries = 0,
      fatal = 0,
      bleeding = 0,
      shellshocked = 0,
      painful = 0,
      bySeverity = {},
      byBodyPart = {},
      byCategory = {},
      byMechanism = {},
      stabilized = 0,
      activeBleedingRate = humanBody.physiology.activeBleedingRate,
      bloodLossPercent = humanBody.physiology.bloodLossPercent,
      painScore = humanBody.physiology.painScore,
      physiologyStatus = humanBody.physiology.status,
      functionalStatus = clone(humanBody.functionalStatus),
    }
    for index = 1, #humanBody.bodyParts do
      local bodyPart = humanBody.bodyParts[index]
      local list = humanBody.injuries[bodyPart]
      summary.byBodyPart[bodyPart] = #list
      for injuryIndex = 1, #list do
        local injury = list[injuryIndex]
        summary.totalInjuries = summary.totalInjuries + 1
        summary.bySeverity[injury.severity] = (summary.bySeverity[injury.severity] or 0) + 1
        summary.byCategory[injury.category] = (summary.byCategory[injury.category] or 0) + 1
        if injury.mechanism then
          summary.byMechanism[injury.mechanism] = (summary.byMechanism[injury.mechanism] or 0) + 1
        end
        if injury.isStabilized then
          summary.stabilized = summary.stabilized + 1
        end
        if injury.isFatal then
          summary.fatal = summary.fatal + 1
        end
        if injury.isBleeding then
          summary.bleeding = summary.bleeding + 1
        end
        if injury.isShellshocked then
          summary.shellshocked = summary.shellshocked + 1
        end
        if injury.isInPain then
          summary.painful = summary.painful + 1
        end
      end
    end
    return summary
  end

  humanBody.toTable = function()
    return {
      version = M._VERSION,
      profile = humanBody.profile,
      bodyParts = copyArray(humanBody.bodyParts),
      injuryChance = humanBody.injuryChance,
      isAlive = humanBody.isAlive,
      causeOfDeath = humanBody.causeOfDeath,
      causesOfDeath = clone(humanBody.causesOfDeath),
      injuries = clone(humanBody.injuries),
      clockMinutes = humanBody.clockMinutes,
      physiology = clone(humanBody.physiology),
      functionalStatus = clone(humanBody.functionalStatus),
      support = clone(humanBody.support),
      protection = clone(humanBody.protection),
      history = clone(humanBody.history),
      historyLimit = humanBody.historyLimit,
      traumaEvents = clone(humanBody.traumaEvents),
      rngState = type(humanBody.rng.getState) == "function" and humanBody.rng:getState() or nil,
    }
  end

  local function clinicalSigns(injury)
    local signs = {}
    if injury.isBleeding then
      signs[#signs + 1] = "Bleeding"
    end
    if injury.isShellshocked then
      signs[#signs + 1] = "Shell shock"
    end
    if injury.isInPain then
      signs[#signs + 1] = "Pain"
    end
    if injury.isFatal then
      signs[#signs + 1] = "Fatal"
    end
    if injury.isStabilized then
      signs[#signs + 1] = "Stabilized"
    end
    return #signs > 0 and table.concat(signs, ", ") or "None"
  end

  local function injuryGroupKey(injury)
    return table.concat({
      injury.name,
      injury.severity,
      tostring(injury.isBleeding),
      tostring(injury.isShellshocked),
      tostring(injury.isInPain),
      tostring(injury.isFatal),
    }, "\31")
  end

  local function collectReportRows(reportOptions)
    local rows = {}
    local ordinal = 0
    for partIndex = 1, #humanBody.bodyParts do
      local bodyPart = humanBody.bodyParts[partIndex]
      local list = humanBody.injuries[bodyPart]
      if #list == 0 and reportOptions.includeEmptyParts == true then
        rows[#rows + 1] = {
          ordinal = "-",
          bodyPart = bodyPart,
          injury = nil,
          ids = {},
          count = 0,
        }
      elseif reportOptions.groupDuplicates == false then
        for injuryIndex = 1, #list do
          ordinal = ordinal + 1
          rows[#rows + 1] = {
            ordinal = ordinal,
            bodyPart = bodyPart,
            injury = list[injuryIndex],
            ids = { list[injuryIndex].id },
            count = 1,
          }
        end
      else
        local groups = {}
        local order = {}
        for injuryIndex = 1, #list do
          local injury = list[injuryIndex]
          local key = injuryGroupKey(injury)
          if not groups[key] then
            groups[key] = { injury = injury, ids = {}, count = 0 }
            order[#order + 1] = key
          end
          local group = groups[key]
          group.count = group.count + 1
          group.ids[#group.ids + 1] = injury.id
        end
        for groupIndex = 1, #order do
          local group = groups[order[groupIndex]]
          ordinal = ordinal + 1
          rows[#rows + 1] = {
            ordinal = ordinal,
            bodyPart = bodyPart,
            injury = group.injury,
            ids = group.ids,
            count = group.count,
          }
        end
      end
    end
    return rows
  end

  local function rowMarker(row, reportOptions)
    if reportOptions.includeIds ~= true then
      return tostring(row.ordinal)
    end
    local ids = {}
    for index = 1, #row.ids do
      ids[index] = tostring(row.ids[index])
    end
    return #ids > 0 and table.concat(ids, ",") or "-"
  end

  local function injuryLabel(row)
    if not row.injury then
      return "None recorded"
    end
    if row.count > 1 then
      return inlineText(row.injury.name) .. " x" .. row.count
    end
    return inlineText(row.injury.name)
  end

  local function compactMedicalReport(subject, reportOptions)
    local summary = humanBody.getSummary()
    local priority = reportPriority(summary, humanBody.isAlive)
    local triage = humanBody.getTriageAssessment()
    local rows = collectReportRows(reportOptions)
    local width = reportWidth(reportOptions.width)
    local lines = {}

    if subject then
      lines[#lines + 1] = truncate("SUBJECT  : " .. subject, width)
    end
    lines[#lines + 1] = "STATUS   : " .. (humanBody.isAlive and "ALIVE" or "DEAD")
    lines[#lines + 1] = "PRIORITY : " .. priority
    lines[#lines + 1] = "TRIAGE   : "
      .. string.upper(triage.category)
      .. " / "
      .. string.upper(triage.color)
    lines[#lines + 1] = "PROFILE  : " .. string.upper(humanBody.profile)
    if reportOptions.includePhysiology ~= false then
      local physiology = humanBody.physiology
      lines[#lines + 1] = truncate(
        "VITALS   : HR "
          .. formatNumber(physiology.heartRate)
          .. " | BP "
          .. formatNumber(physiology.systolicPressure)
          .. "/"
          .. formatNumber(physiology.diastolicPressure)
          .. " | RR "
          .. formatNumber(physiology.respiratoryRate)
          .. " | SpO2 "
          .. formatNumber(physiology.oxygenSaturation)
          .. "% | Pain "
          .. formatNumber(physiology.painScore)
          .. "/10",
        width
      )
    end
    if not humanBody.isAlive then
      lines[#lines + 1] = truncate("CAUSE    : " .. humanBody.causeOfDeath, width)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "INJURY DETAILS"
    lines[#lines + 1] = string.rep("-", width)

    if #rows == 0 then
      lines[#lines + 1] = "No injuries recorded."
    else
      for index = 1, #rows do
        local row = rows[index]
        if row.injury then
          local severity = reportOptions.includeSeverity == false and ""
            or " [" .. string.upper(row.injury.severity) .. "]"
          lines[#lines + 1] = truncate(
            rowMarker(row, reportOptions)
              .. ". "
              .. humanizeIdentifier(row.bodyPart)
              .. " - "
              .. injuryLabel(row)
              .. severity,
            width
          )
          lines[#lines + 1] = truncate("   Clinical signs: " .. clinicalSigns(row.injury), width)
        else
          lines[#lines + 1] = "- " .. humanizeIdentifier(row.bodyPart) .. ": None recorded"
        end
      end
    end

    lines[#lines + 1] = string.rep("-", width)
    lines[#lines + 1] = "CLINICAL SUMMARY"
    lines[#lines + 1] = "Total: "
      .. summary.totalInjuries
      .. " | Bleeding: "
      .. summary.bleeding
      .. " | Painful: "
      .. summary.painful
      .. " | Shell shock: "
      .. summary.shellshocked
      .. " | Fatal: "
      .. summary.fatal
    local assessmentLines =
      wrapText("ASSESSMENT: " .. assessmentText(priority, summary, humanBody.causeOfDeath), width)
    for index = 1, #assessmentLines do
      lines[#lines + 1] = assessmentLines[index]
    end
    return table.concat(lines, "\n")
  end

  local function detailedMedicalReport(subject, reportOptions)
    local width = reportWidth(reportOptions.width)
    local summary = humanBody.getSummary()
    local priority = reportPriority(summary, humanBody.isAlive)
    local triage = humanBody.getTriageAssessment()
    local rows = collectReportRows(reportOptions)
    local lines = {}

    lines[#lines + 1] = boxRule(width, "=")
    lines[#lines + 1] = boxLine("MEDICAL ASSESSMENT REPORT", width, "center")
    lines[#lines + 1] = boxLine("TRAUMA SIMULATION RECORD", width, "center")
    lines[#lines + 1] = boxRule(width, "=")
    lines[#lines + 1] = boxLine(padRight("Subject", 13) .. ": " .. subject, width)
    lines[#lines + 1] =
      boxLine(padRight("Status", 13) .. ": " .. (humanBody.isAlive and "ALIVE" or "DEAD"), width)
    lines[#lines + 1] = boxLine(padRight("Priority", 13) .. ": " .. priority, width)
    lines[#lines + 1] = boxLine(
      padRight("Triage", 13)
        .. ": "
        .. string.upper(triage.category)
        .. " / "
        .. string.upper(triage.color),
      width
    )
    lines[#lines + 1] = boxLine(
      padRight("Profile", 13)
        .. ": "
        .. string.upper(humanBody.profile)
        .. " ("
        .. #humanBody.bodyParts
        .. " body parts)",
      width
    )
    if not humanBody.isAlive then
      lines[#lines + 1] =
        boxLine(padRight("Cause of death", 13) .. ": " .. humanBody.causeOfDeath, width)
    end

    lines[#lines + 1] = boxRule(width, "-")
    lines[#lines + 1] = boxLine("CLINICAL SUMMARY", width)
    lines[#lines + 1] = boxLine(
      "Total: "
        .. summary.totalInjuries
        .. " | Bleeding: "
        .. summary.bleeding
        .. " | Painful: "
        .. summary.painful
        .. " | Shell shock: "
        .. summary.shellshocked
        .. " | Fatal: "
        .. summary.fatal,
      width
    )

    if reportOptions.includePhysiology ~= false then
      local physiology = humanBody.physiology
      local functional = humanBody.functionalStatus
      lines[#lines + 1] = boxRule(width, "-")
      lines[#lines + 1] = boxLine("PHYSIOLOGY & FUNCTION", width)
      lines[#lines + 1] = boxLine(
        "HR: "
          .. formatNumber(physiology.heartRate)
          .. " bpm | BP: "
          .. formatNumber(physiology.systolicPressure)
          .. "/"
          .. formatNumber(physiology.diastolicPressure)
          .. " | RR: "
          .. formatNumber(physiology.respiratoryRate)
          .. " | SpO2: "
          .. formatNumber(physiology.oxygenSaturation)
          .. "% | Pain: "
          .. formatNumber(physiology.painScore)
          .. "/10",
        width
      )
      lines[#lines + 1] = boxLine(
        "State: "
          .. string.upper(physiology.status)
          .. " | AVPU: "
          .. string.upper(physiology.consciousness)
          .. " | Blood loss: "
          .. formatNumber(physiology.bloodLossPercent)
          .. "% | Active bleeding: "
          .. formatNumber(physiology.activeBleedingRate)
          .. " mL/min",
        width
      )
      lines[#lines + 1] = boxLine(
        "Mobility: "
          .. math.floor(functional.mobility * 100 + 0.5)
          .. "% | Dexterity: "
          .. math.floor(functional.dexterity * 100 + 0.5)
          .. "% | Overall function: "
          .. math.floor(functional.overall * 100 + 0.5)
          .. "% | Elapsed: "
          .. formatNumber(humanBody.clockMinutes)
          .. " min",
        width
      )
    end

    lines[#lines + 1] = boxRule(width, "-")
    lines[#lines + 1] = boxLine("INJURY DETAILS", width)
    if #rows == 0 then
      lines[#lines + 1] = boxLine("No injuries recorded.", width)
      lines[#lines + 1] = boxRule(width, "-")
    else
      local includeSeverity = reportOptions.includeSeverity ~= false
      local markerWidth = reportOptions.includeIds == true and 7 or 4
      local bodyPartWidth = 16
      local severityWidth = includeSeverity and 10 or 0
      local columnCount = includeSeverity and 5 or 4
      local fixedWidth = markerWidth + bodyPartWidth + severityWidth
      local flexibleWidth = width - (3 * columnCount + 1) - fixedWidth
      local injuryWidth = math.floor(flexibleWidth * 0.46)
      local signsWidth = flexibleWidth - injuryWidth
      local widths = { markerWidth, bodyPartWidth, injuryWidth }
      local headings = {
        reportOptions.includeIds == true and "IDs" or "No.",
        "Body part",
        "Injury",
      }
      if includeSeverity then
        widths[#widths + 1] = severityWidth
        headings[#headings + 1] = "Severity"
      end
      widths[#widths + 1] = signsWidth
      headings[#headings + 1] = "Clinical signs"

      lines[#lines + 1] = tableRule(widths, "-")
      lines[#lines + 1] = tableLine(headings, widths)
      lines[#lines + 1] = tableRule(widths, "=")
      for index = 1, #rows do
        local row = rows[index]
        local values = {
          rowMarker(row, reportOptions),
          humanizeIdentifier(row.bodyPart),
          injuryLabel(row),
        }
        if includeSeverity then
          values[#values + 1] = row.injury and string.upper(row.injury.severity) or "-"
        end
        values[#values + 1] = row.injury and clinicalSigns(row.injury) or "-"
        lines[#lines + 1] = tableLine(values, widths)
      end
      lines[#lines + 1] = tableRule(widths, "-")
    end

    lines[#lines + 1] = boxLine("ASSESSMENT", width)
    local assessmentLines =
      boxWrappedLines(assessmentText(priority, summary, humanBody.causeOfDeath), width)
    for index = 1, #assessmentLines do
      lines[#lines + 1] = assessmentLines[index]
    end
    lines[#lines + 1] = boxRule(width, "-")
    lines[#lines + 1] =
      boxLine("Generated by Human Body Injury Generator v" .. M._VERSION, width, "center")
    lines[#lines + 1] = boxRule(width, "=")
    return table.concat(lines, "\n")
  end

  humanBody.generateMedicalReport = function(first, second)
    local reportOptions = methodArgument(humanBody, first, second)
    reportOptions = expectTable(reportOptions, "options")
    local layout = reportOptions.layout or "compact"
    if layout == "compact" then
      return compactMedicalReport(nil, reportOptions)
    elseif layout == "detailed" then
      local subject = reportOptions.subject == nil and "Unknown"
        or inlineText(reportOptions.subject)
      return detailedMedicalReport(subject, reportOptions)
    end
    error("report layout must be 'compact' or 'detailed'", 2)
  end

  humanBody.getPrettyMedicalReport = function(first, second, third)
    local name, reportOptions = methodArguments(humanBody, first, second, third)
    reportOptions = expectTable(reportOptions, "options")
    name = name == nil and "Unknown" or inlineText(name)
    local layout = reportOptions.layout or "detailed"
    if layout == "detailed" then
      return detailedMedicalReport(name, reportOptions)
    elseif layout == "compact" then
      return compactMedicalReport(name, reportOptions)
    end
    error("report layout must be 'compact' or 'detailed'", 2)
  end

  humanBody:setCallbacks(callbacks)
  recalculatePhysiology()
  return humanBody
end

function M.restoreHumanBody(snapshot, options)
  if type(snapshot) ~= "table" then
    error("snapshot must be a table", 2)
  end
  options = expectTable(options, "options")
  local bodyOptions = clone(options)
  local restoredCallbacks = {
    onInjury = bodyOptions.onInjury,
    onDeath = bodyOptions.onDeath,
    onHeal = bodyOptions.onHeal,
    onTreatment = bodyOptions.onTreatment,
    onProgress = bodyOptions.onProgress,
    onTrauma = bodyOptions.onTrauma,
  }
  for name in pairs(restoredCallbacks) do
    bodyOptions[name] = nil
  end
  if snapshot.profile and catalog.profiles[snapshot.profile] then
    bodyOptions.profile = snapshot.profile
    bodyOptions.bodyParts = nil
  else
    bodyOptions.bodyParts = snapshot.bodyParts
  end
  bodyOptions.injuryChance = snapshot.injuryChance or bodyOptions.injuryChance
  if options.historyLimit == nil and snapshot.historyLimit ~= nil then
    bodyOptions.historyLimit = snapshot.historyLimit
  end
  if snapshot.physiology and snapshot.physiology.baseline then
    bodyOptions.physiology = snapshot.physiology.baseline
  end
  local body = M.getHumanBody(bodyOptions)

  local parts = snapshot.bodyParts or body.bodyParts
  local injuries = snapshot.injuries or {}
  for partIndex = 1, #parts do
    local bodyPart = parts[partIndex]
    local list = injuries[bodyPart] or {}
    for injuryIndex = 1, #list do
      body.applyInjury(bodyPart, list[injuryIndex], {
        allowAfterDeath = true,
        id = list[injuryIndex].id,
      })
    end
  end
  body.isAlive = snapshot.isAlive ~= false
  body.causeOfDeath = snapshot.causeOfDeath or "n/a"
  body.causesOfDeath = clone(snapshot.causesOfDeath or {})
  body.clockMinutes = snapshot.clockMinutes or 0
  body.protection = clone(snapshot.protection or {})
  body.support = clone(snapshot.support or body.support)
  body.support.treatments = body.support.treatments or {}
  local legacyFluids = false
  local supportEntries = {}
  for index = 1, #body.support.treatments do
    local entry = body.support.treatments[index]
    if entry.id == "iv_fluids" and entry.amount == nil then
      legacyFluids = true
    else
      supportEntries[#supportEntries + 1] = entry
    end
  end
  if legacyFluids and (body.support.volumeSupport or 0) > 0 then
    -- 3.0 snapshots stored only the total; it starts wearing off from the save time.
    supportEntries[#supportEntries + 1] = {
      id = "iv_fluids",
      timeMinutes = body.clockMinutes,
      amount = body.support.volumeSupport,
    }
  end
  body.support.treatments = supportEntries
  body.history = clone(snapshot.history or body.history)
  if body.historyLimit then
    while #body.history > body.historyLimit do
      table.remove(body.history, 1)
    end
  end
  body.traumaEvents = clone(snapshot.traumaEvents or {})
  if snapshot.physiology then
    body.physiology = clone(snapshot.physiology)
  end
  if snapshot.rngState and type(body.rng.setState) == "function" then
    body.rng:setState(snapshot.rngState)
  end
  body:getPhysiology()
  body:setCallbacks(restoredCallbacks)
  return body
end

return M
