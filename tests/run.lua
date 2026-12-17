package.path = "./?.lua;./?/init.lua;" .. package.path

local human = require("lib.humanBodyInjuryGenerator")

local tests = {}

local function test(name, callback)
  tests[#tests + 1] = { name = name, callback = callback }
end

local function fail(message)
  error(message, 2)
end

local function assertTrue(value, message)
  if value ~= true then
    fail(message or ("expected true, got " .. tostring(value)))
  end
end

local function assertFalse(value, message)
  if value ~= false then
    fail(message or ("expected false, got " .. tostring(value)))
  end
end

local function assertEqual(actual, expected, message)
  if actual ~= expected then
    fail(
      (message and (message .. ": ") or "")
        .. "expected "
        .. tostring(expected)
        .. ", got "
        .. tostring(actual)
    )
  end
end

local function assertContains(value, expected, message)
  if not string.find(value, expected, 1, true) then
    fail(
      (message and (message .. ": ") or "")
        .. "expected '"
        .. value
        .. "' to contain '"
        .. expected
        .. "'"
    )
  end
end

local function assertError(callback, expected)
  local ok, message = pcall(callback)
  if ok then
    fail("expected an error")
  end
  if expected then
    assertContains(tostring(message), expected)
  end
end

local function customInjury(name, overrides)
  local result = {
    name = name,
    severity = "moderate",
    isFatal = false,
    isBleeding = false,
    isShellshocked = false,
    isInPain = false,
  }
  for key, value in pairs(overrides or {}) do
    result[key] = value
  end
  return result
end

test("exposes a semantic version", function()
  assertEqual(human._VERSION, "3.1.0")
end)

test("uses reproducible independent random generators", function()
  local first = human.newRandom(12345)
  local second = human.newRandom(12345)
  for _ = 1, 20 do
    assertEqual(first:random(), second:random())
  end
  assertError(function()
    human.newRandom("bad")
  end, "seed must be a number")
end)

test("supports custom random functions", function()
  local injury = human.generateInjury("arm", {
    rng = function()
      return 0
    end,
    name = "scratch",
  })
  assertEqual(injury.name, "scratch")
  assertError(function()
    human.generateInjury("arm", {
      rng = function()
        return 1
      end,
    })
  end, "[0, 1)")
end)

test("preserves the compatibility boolean helper", function()
  local alwaysLow = function()
    return 0
  end
  assertTrue(human.generateRandomTrueOrFalse(nil, alwaysLow))
  assertFalse(human.generateRandomTrueOrFalse(0, alwaysLow))
  assertFalse(human.generateRandomTrueOrFalse(5, function()
    return 0.9
  end))
  assertError(function()
    human.generateRandomTrueOrFalse(-1)
  end, "non-negative integer")
end)

test("provides classic and extended body profiles", function()
  assertEqual(#human.getBodyParts("classic"), 9)
  assertEqual(#human.getBodyParts("extended"), 14)
  local body = human.getHumanBody({ seed = 1 })
  assertEqual(body.profile, "classic")
  assertTrue(body.body.leftHand == nil)
  local extended = human.getHumanBody({ profile = "extended", seed = 1 })
  assertTrue(extended.body.leftHand ~= nil)
  assertTrue(extended.body.pelvis ~= nil)
  assertTrue(extended.body.rightFoot ~= nil)
end)

test("supports custom body part subsets", function()
  local body = human.getHumanBody({ bodyParts = { "head", "torso" }, seed = 1 })
  assertEqual(body.profile, "custom")
  assertEqual(#body.bodyParts, 2)
  assertTrue(body.body.head ~= nil)
  assertTrue(body.body.leftArm == nil)
  assertError(function()
    human.getHumanBody({ bodyParts = { "head", "head" } })
  end, "duplicate body part")
end)

test("returns defensive copies of catalogs", function()
  local first = human.getInjuryCatalog("leftArm")
  local original = first[1].name
  first[1].name = "changed"
  local second = human.getInjuryCatalog("arm")
  assertEqual(second[1].name, original)
end)

test("preserves original catalog injury names", function()
  local expected = {
    leg = "severe deep cut",
    arm = "broken bone",
    torso = "heart failure",
    shoulder = "Hill Sachs lesion",
    neck = "decapitation",
    head = "skull fracture",
  }
  for region, name in pairs(expected) do
    local found = false
    local entries = human.getInjuryCatalog(region)
    for index = 1, #entries do
      if entries[index].name == name then
        found = true
        break
      end
    end
    assertTrue(found, "missing original injury name: " .. name)
  end
end)

test("significantly expands the catalog", function()
  local all = human.getInjuryCatalog()
  local count = 0
  for _, entries in pairs(all) do
    count = count + #entries
  end
  assertTrue(count >= 240, "expected at least 240 injury templates")
  assertTrue(#all.hand > 0)
  assertTrue(#all.foot > 0)
  assertTrue(#all.pelvis > 0)
end)

test("generates only the requested severity", function()
  local injury = human.generateInjury("head", {
    seed = 1,
    rng = human.newRandom(2),
    severity = "critical",
  })
  assertEqual(injury.severity, "critical")
  assertError(function()
    human.generateInjury("head", { severity = "nonexistent" })
  end, "no matching head injury")
end)

test("resolves attributes only on the selected injury", function()
  local injury = human.generateInjury("neck", {
    name = "decapitation",
    rng = human.newRandom(10),
  })
  assertTrue(injury.isFatal)
  assertTrue(injury.isBleeding)
  assertTrue(injury.isShellshocked)
  assertTrue(injury.isShellShocked)
  assertTrue(injury.isInPain)
end)

test("keeps all named compatibility generators mapped correctly", function()
  local cases = {
    { "getRandomHeadInjury", "head" },
    { "getRandomNeckInjury", "neck" },
    { "getRandomShoulderInjury", "shoulder" },
    { "getRandomArmInjury", "arm" },
    { "getRandomHandInjury", "hand" },
    { "getRandomTorsoInjury", "torso" },
    { "getRandomPelvisInjury", "pelvis" },
    { "getRandomLegInjury", "leg" },
    { "getRandomFootInjury", "foot" },
  }
  for index = 1, #cases do
    local result = human[cases[index][1]]({ rng = human.newRandom(index) })
    assertEqual(result.region, cases[index][2])
  end
end)

test("can suppress fatal outcomes", function()
  local injury = human.generateInjury("neck", {
    name = "decapitation",
    allowFatal = false,
    rng = human.newRandom(1),
  })
  assertFalse(injury.isFatal)
end)

test("direct body part generation does not record an injury", function()
  local body = human.getHumanBody({ seed = 1 })
  local injury = body.body.leftArm.injure({ name = "scratch" })
  assertEqual(injury.name, "scratch")
  assertEqual(#body.injuries.leftArm, 0)
end)

test("supports dot and colon method calls", function()
  local body = human.getHumanBody({ seed = 2 })
  body.causeInjury("leftArm", { name = "scratch" })
  body:causeInjury("rightArm", { name = "scratch" })
  assertEqual(#body.injuries.leftArm, 1)
  assertEqual(#body.injuries.rightArm, 1)
  assertContains(body:getPrettyMedicalReport("Test Subject"), "Subject      : Test Subject")
  assertContains(body.getPrettyMedicalReport("Dot Subject"), "Subject      : Dot Subject")
end)

test("honors injury chance and max injury limits", function()
  local body = human.getHumanBody({ seed = 3 })
  local none, noneFatal = body.causeInjuries({ injuryChance = 0 })
  assertEqual(#none, 0)
  assertFalse(noneFatal)
  local records = body:causeInjuries({
    injuryChance = 1,
    maxInjuries = 3,
    allowFatal = false,
  })
  assertEqual(#records, 3)
  assertEqual(records[1].bodyPart, "head")
  assertEqual(records[2].bodyPart, "neck")
  assertEqual(records[3].bodyPart, "leftShoulder")
end)

test("supports custom weighted catalogs and stopping on fatal injury", function()
  local body = human.getHumanBody({ seed = 31 })
  local records, fatal = body:causeInjuries({
    injuryChance = 1,
    stopOnFatal = true,
    catalog = {
      {
        name = "test fatality",
        severity = "critical",
        weight = 1,
        fatal = true,
        bleeding = true,
        shellshocked = true,
        pain = true,
      },
    },
  })
  assertEqual(#records, 1)
  assertEqual(records[1].bodyPart, "head")
  assertTrue(fatal)
end)

test("returns useful fatality results and preserves the first cause", function()
  local body = human.getHumanBody({ seed = 4 })
  local records, fatal = body:causeInjuries({
    bodyParts = { "neck" },
    injuryChance = 1,
    name = "decapitation",
  })
  assertEqual(#records, 1)
  assertTrue(fatal)
  assertFalse(body.isAlive)
  assertEqual(body.causeOfDeath, "decapitation")

  body:applyInjury("head", customInjury("second fatal injury", { isFatal = true }), {
    allowAfterDeath = true,
  })
  assertEqual(body.causeOfDeath, "decapitation")
  assertEqual(#body.causesOfDeath, 2)
end)

test("does not add injuries after death unless explicitly allowed", function()
  local body = human.getHumanBody({ seed = 5 })
  body:applyInjury("neck", customInjury("fatal", { isFatal = true }))
  local injury, reason = body:causeInjury("head", { name = "scratch" })
  assertEqual(injury, nil)
  assertEqual(reason, "subject is dead")
  local records, fatal = body:causeInjuries({ injuryChance = 1 })
  assertEqual(#records, 0)
  assertFalse(fatal)
end)

test("accepts custom injuries and metadata", function()
  local body = human.getHumanBody({ profile = "extended", seed = 6 })
  local record = body:applyInjury("leftHand", {
    name = "magical burn",
    severity = "severe",
    isBleeding = false,
    isShellShocked = true,
    isInPain = true,
    isFatal = false,
    metadata = { sourceSpell = "fireball" },
  })
  assertEqual(record.id, 1)
  assertEqual(record.bodyPart, "leftHand")
  assertTrue(record.isShellshocked)
  assertEqual(record.metadata.sourceSpell, "fireball")
end)

test("reports shell shock and keeps substring injury names distinct", function()
  local body = human.getHumanBody({ profile = "classic", seed = 7 })
  body:applyInjury(
    "leftArm",
    customInjury("deep cut", {
      severity = "severe",
      isShellshocked = true,
    })
  )
  body:applyInjury(
    "leftArm",
    customInjury("severe deep cut", {
      severity = "severe",
    })
  )
  local report = body:generateMedicalReport()
  assertContains(report, "deep cut")
  assertContains(report, "severe deep cut")
  assertContains(report, "Shell shock")
end)

test("groups only exact duplicate injuries", function()
  local body = human.getHumanBody({ seed = 8 })
  body:applyInjury("head", customInjury("scratch", { severity = "minor" }))
  body:applyInjury("head", customInjury("scratch", { severity = "minor" }))
  assertContains(body:generateMedicalReport(), "scratch x2 [MINOR]")
  local ungrouped = body:generateMedicalReport({ groupDuplicates = false })
  assertFalse(string.find(ungrouped, "x2", 1, true) ~= nil)
end)

test("reports body parts in deterministic anatomical order", function()
  local body = human.getHumanBody({ seed = 9 })
  body:applyInjury("neck", customInjury("neck mark"))
  body:applyInjury("head", customInjury("head mark"))
  local report = body:generateMedicalReport()
  local headPosition = string.find(report, "Head - head mark", 1, true)
  local neckPosition = string.find(report, "Neck - neck mark", 1, true)
  assertTrue(headPosition < neckPosition)
end)

test("summarizes injury attributes", function()
  local body = human.getHumanBody({ seed = 10 })
  body:applyInjury(
    "torso",
    customInjury("one", {
      severity = "critical",
      isBleeding = true,
      isShellshocked = true,
      isInPain = true,
    })
  )
  body:applyInjury("leftLeg", customInjury("two", { severity = "minor" }))
  local summary = body:getSummary()
  assertEqual(summary.totalInjuries, 2)
  assertEqual(summary.bleeding, 1)
  assertEqual(summary.shellshocked, 1)
  assertEqual(summary.painful, 1)
  assertEqual(summary.bySeverity.critical, 1)
  assertEqual(summary.byBodyPart.leftLeg, 1)
end)

test("heals by id, name, or predicate", function()
  local body = human.getHumanBody({ seed = 11 })
  local first = body:applyInjury("leftLeg", customInjury("bruise"))
  body:applyInjury("leftLeg", customInjury("bruise"))
  body:applyInjury("leftLeg", customInjury("cut"))
  assertEqual(#body:healInjury("leftLeg", first.id), 1)
  assertEqual(#body:healInjury("leftLeg", "bruise", true), 1)
  assertEqual(#body:healInjury("leftLeg", function(value)
    return value.name == "cut"
  end), 1)
  assertEqual(#body.injuries.leftLeg, 0)
end)

test("clears one body part or the entire body", function()
  local body = human.getHumanBody({ seed = 32 })
  body:applyInjury("head", customInjury("one"))
  body:applyInjury("torso", customInjury("two"))
  assertEqual(#body:clearInjuries("head"), 1)
  assertEqual(body:getSummary().totalInjuries, 1)
  assertEqual(#body:clearInjuries(), 1)
  assertEqual(body:getSummary().totalInjuries, 0)
end)

test("revives and resets bodies explicitly", function()
  local healed = 0
  local body = human.getHumanBody({
    seed = 12,
    onHeal = function()
      healed = healed + 1
    end,
  })
  body:applyInjury("neck", customInjury("fatal", { isFatal = true }))
  body:revive(true)
  assertTrue(body.isAlive)
  assertEqual(body.causeOfDeath, "n/a")
  assertEqual(#body.injuries.neck, 0)
  assertEqual(healed, 1)
  body:applyInjury("head", customInjury("scratch"))
  body:reset()
  assertEqual(body:getSummary().totalInjuries, 0)
end)

test("serializes and restores body state", function()
  local body = human.getHumanBody({ profile = "classic", seed = 13 })
  local torso = body:applyInjury("torso", customInjury("torso bruise", { isInPain = true }))
  local head = body:applyInjury("head", customInjury("head cut", { isBleeding = true }))
  local restored = human.restoreHumanBody(body:toTable(), { seed = 14 })
  assertEqual(restored.profile, "classic")
  assertEqual(restored:getSummary().totalInjuries, 2)
  assertEqual(restored.injuries.head[1].name, "head cut")
  assertEqual(restored.injuries.torso[1].name, "torso bruise")
  assertEqual(restored.injuries.head[1].id, head.id)
  assertEqual(restored.injuries.torso[1].id, torso.id)
end)

test("restores callbacks without replaying historical events", function()
  local original = human.getHumanBody({ seed = 33 })
  original:applyInjury("head", customInjury("old injury"))
  local callbackCount = 0
  local restored = human.restoreHumanBody(original:toTable(), {
    seed = 34,
    onInjury = function()
      callbackCount = callbackCount + 1
    end,
  })
  assertEqual(callbackCount, 0)
  restored:applyInjury("head", customInjury("new injury"))
  assertEqual(callbackCount, 1)
end)

test("emits lifecycle callbacks", function()
  local counts = { injury = 0, death = 0, heal = 0 }
  local body = human.getHumanBody({
    seed = 15,
    onInjury = function()
      counts.injury = counts.injury + 1
    end,
    onDeath = function()
      counts.death = counts.death + 1
    end,
    onHeal = function()
      counts.heal = counts.heal + 1
    end,
  })
  body:applyInjury("neck", customInjury("fatal", { isFatal = true }))
  body:healInjury("neck", "fatal")
  assertEqual(counts.injury, 1)
  assertEqual(counts.death, 1)
  assertEqual(counts.heal, 1)
end)

test("validates public inputs", function()
  assertError(function()
    human.getHumanBody({ injuryChance = 2 })
  end, "between 0 and 1")
  assertError(function()
    human.generateInjury("unknown")
  end, "unknown body part or region")
  local body = human.getHumanBody({ seed = 16 })
  assertError(function()
    body:causeInjury("tail")
  end, "not present")
  assertError(function()
    body:applyInjury("head", { name = "bad", isFatal = "yes" })
  end, "must be a boolean")
end)

test("uses a safe default report subject", function()
  local body = human.getHumanBody({ seed = 17 })
  assertContains(body:getPrettyMedicalReport(), "Subject      : Unknown")
  assertContains(body:generateMedicalReport(), "No injuries recorded.")
  local expanded = body:generateMedicalReport({ includeEmptyParts = true })
  assertContains(expanded, "- Head: None recorded")
  assertFalse(string.find(expanded, "No injuries recorded.", 1, true) ~= nil)
end)

test("renders a detailed aligned medical assessment", function()
  local body = human.getHumanBody({ profile = "extended", seed = 18 })
  body:applyInjury(
    "torso",
    customInjury("penetrating wound", {
      severity = "critical",
      isBleeding = true,
      isShellshocked = true,
      isInPain = true,
    })
  )
  local report = body:getPrettyMedicalReport("Test\nSubject", { includeIds = true })
  assertContains(report, "MEDICAL ASSESSMENT REPORT")
  assertContains(report, "TRAUMA SIMULATION RECORD")
  assertContains(report, "Subject      : Test Subject")
  assertContains(report, "Priority     : CRITICAL")
  assertContains(report, "CLINICAL SUMMARY")
  assertContains(report, "INJURY DETAILS")
  assertContains(report, "Clinical signs")
  assertContains(report, "Bleeding, Shell shock, Pain")
  assertContains(report, "ASSESSMENT")

  for line in (report .. "\n"):gmatch("(.-)\n") do
    assertEqual(#line, 100, "every detailed report row should match the configured width")
  end
end)

test("supports compact, detailed, and width-configured reports", function()
  local body = human.getHumanBody({ seed = 19 })
  body:applyInjury("head", customInjury("scratch", { severity = "minor" }))
  local compact = body:getPrettyMedicalReport("Compact", { layout = "compact", width = 72 })
  assertContains(compact, "SUBJECT  : Compact")
  assertContains(compact, "PRIORITY : MINOR")
  assertContains(compact, "INJURY DETAILS")

  local detailed = body:generateMedicalReport({
    layout = "detailed",
    subject = "Generated Subject",
    width = 72,
    includeSeverity = false,
  })
  assertContains(detailed, "Subject      : Generated Subject")
  assertFalse(string.find(detailed, "Severity", 1, true) ~= nil)
  for line in (detailed .. "\n"):gmatch("(.-)\n") do
    assertEqual(#line, 72)
  end

  assertError(function()
    body:getPrettyMedicalReport("Invalid", { width = 50 })
  end, "between 72 and 160")
  assertError(function()
    body:generateMedicalReport({ layout = "unknown" })
  end, "compact")
end)

test("shows death status and cause prominently", function()
  local body = human.getHumanBody({ seed = 20 })
  body:applyInjury("neck", customInjury("catastrophic neck injury", { isFatal = true }))
  local report = body:getPrettyMedicalReport("Casualty")
  assertContains(report, "Status       : DEAD")
  assertContains(report, "Priority     : DECEASED")
  assertContains(report, "Cause of death: catastrophic neck injury")
end)

test("publishes rich catalog statistics and simulation data", function()
  local stats = human.getCatalogStats()
  assertEqual(stats.regions, 9)
  assertTrue(stats.templates >= 240)
  assertTrue(stats.distinctNames >= 200)
  assertTrue(stats.byCategory.ballistic > 0)
  assertTrue(stats.byCategory.burn > 0)

  local mechanisms = human.getTraumaMechanisms()
  local treatments = human.getTreatmentCatalog()
  assertTrue(mechanisms.ballistic ~= nil)
  assertTrue(mechanisms.blast ~= nil)
  assertTrue(treatments.tourniquet ~= nil)
  assertTrue(treatments.surgical_control ~= nil)
  mechanisms.ballistic.label = "changed"
  assertFalse(human.getTraumaMechanisms().ballistic.label == "changed")
end)

test("enriches every generated injury with gameplay attributes", function()
  local injury = human.generateInjury("head", {
    name = "gunshot wound to the head",
    mechanism = "ballistic",
    allowFatal = false,
    rng = human.newRandom(44),
  })
  assertEqual(injury.category, "ballistic")
  assertEqual(injury.mechanism, "ballistic")
  assertEqual(injury.isFatal, false)
  assertTrue(injury.painScore >= 0 and injury.painScore <= 10)
  assertTrue(injury.functionLoss >= 0 and injury.functionLoss <= 1)
  assertEqual(injury.bleedingControl, 0)
  assertEqual(#injury.treatments, 0)
end)

test("produces deterministic mechanism-driven trauma events", function()
  local first = human.getHumanBody({ profile = "extended", seed = 1001 })
  local second = human.getHumanBody({ profile = "extended", seed = 1001 })
  local options = { mechanism = "blast", intensity = 0.72, count = 5, allowFatal = false }
  local firstEvent = first:applyTrauma(options)
  local secondEvent = second:applyTrauma(options)
  assertEqual(firstEvent.mechanism, "blast")
  assertEqual(#firstEvent.injuries, 5)
  assertEqual(#firstEvent.injuries, #secondEvent.injuries)
  for index = 1, #firstEvent.injuries do
    assertEqual(firstEvent.injuries[index].name, secondEvent.injuries[index].name)
    assertEqual(firstEvent.injuries[index].bodyPart, secondEvent.injuries[index].bodyPart)
    assertEqual(firstEvent.injuries[index].mechanism, "blast")
  end
end)

test("uses protection to mitigate or prevent trauma", function()
  local body = human.getHumanBody({ profile = "extended", seed = 1002 })
  body:setProtection("torso", { ballistic = 1 })
  local event = body:applyTrauma({
    mechanism = "ballistic",
    intensity = 1,
    count = 3,
    bodyParts = { "torso" },
  })
  assertEqual(#event.injuries, 0)
  assertEqual(#event.prevented, 3)
  assertEqual(body:getProtection("torso").ballistic, 1)
  assertError(function()
    body:setProtection("torso", { ballistic = 2 })
  end, "at most 1")
end)

test("models physiology and time-based blood loss", function()
  local body = human.getHumanBody({
    seed = 1003,
    physiology = { bloodVolumeMl = 4000, heartRate = 60 },
  })
  body:applyInjury(
    "leftArm",
    customInjury("arterial wound", {
      severity = "severe",
      category = "vascular",
      isBleeding = true,
      isInPain = true,
      bleedingRate = 50,
    })
  )
  local progress = body:advanceTime(10, { allowDeath = false })
  assertEqual(progress.bloodLossMl, 500)
  assertEqual(progress.physiology.bloodLossPercent, 12.5)
  assertTrue(progress.physiology.heartRate > 60)
  assertTrue(progress.physiology.systolicPressure < 118)
  assertEqual(body.clockMinutes, 10)
end)

test("applies targeted hemorrhage control and reduces deterioration", function()
  local body = human.getHumanBody({ seed = 1004 })
  local injury = body:applyInjury(
    "rightLeg",
    customInjury("femoral artery wound", {
      severity = "critical",
      category = "vascular",
      isBleeding = true,
      bleedingRate = 100,
    })
  )
  local treatment = body:applyTreatment("tourniquet", injury.id)
  assertTrue(treatment.applied)
  assertEqual(treatment.targetIds[1], injury.id)
  local stored = body:getInjuryById(injury.id)
  assertTrue(stored.bleedingControl >= 0.98)
  assertTrue(stored.isStabilized)
  local progress = body:advanceTime(10, { allowDeath = false })
  assertTrue(progress.bloodLossMl <= 21)
end)

test("distinguishes internal and external bleeding treatments", function()
  local body = human.getHumanBody({ seed = 1005 })
  local internal = body:applyInjury(
    "torso",
    customInjury("splenic laceration", {
      severity = "critical",
      category = "organ",
      isBleeding = true,
      bleedingType = "internal",
      bleedingRate = 80,
    })
  )
  assertFalse(body:applyTreatment("direct_pressure", internal.id).applied)
  assertTrue(body:applyTreatment("surgical_control", internal.id).applied)
  assertTrue(body:getInjuryById(internal.id).bleedingControl >= 0.96)
end)

test("applies subject support and improves simulated vitals", function()
  local body = human.getHumanBody({ seed = 1006 })
  body:applyInjury(
    "torso",
    customInjury("lung injury", {
      severity = "critical",
      category = "respiratory",
      respiratoryImpact = 0.7,
      isInPain = true,
    })
  )
  local beforeOxygen = body:getPhysiology().oxygenSaturation
  assertTrue(body:applyTreatment("oxygen").applied)
  assertTrue(body:getPhysiology().oxygenSaturation > beforeOxygen)

  body:applyInjury(
    "leftArm",
    customInjury("bleeding wound", {
      isBleeding = true,
      bleedingRate = 100,
    })
  )
  body:advanceTime(15, { allowDeath = false })
  local beforeFluids = body:getPhysiology().systolicPressure
  assertTrue(body:applyTreatment("iv_fluids", nil, { amount = 700 }).applied)
  assertTrue(body:getPhysiology().systolicPressure > beforeFluids)
end)

test("provides prioritized treatment recommendations", function()
  local body = human.getHumanBody({ profile = "extended", seed = 1007 })
  body:applyInjury(
    "leftLeg",
    customInjury("open leg fracture", {
      severity = "critical",
      category = "fracture",
      isBleeding = true,
      bleedingRate = 60,
      functionLoss = 0.9,
    })
  )
  local recommendations = body:getTreatmentRecommendations()
  assertTrue(#recommendations >= 2)
  assertEqual(recommendations[1].priority, 1)
  local foundSplint = false
  for index = 1, #recommendations do
    if recommendations[index].treatment == "splint" then
      foundSplint = true
    end
  end
  assertTrue(foundSplint)
end)

test("computes START-inspired game triage assessments", function()
  local delayed = human.getHumanBody({ profile = "extended", seed = 1008 })
  delayed:applyInjury(
    "leftLeg",
    customInjury("disabling fracture", {
      severity = "severe",
      category = "fracture",
      functionLoss = 1,
    })
  )
  assertEqual(delayed:getTriageAssessment().category, "delayed")

  local immediate = human.getHumanBody({ seed = 1009 })
  immediate:applyInjury(
    "head",
    customInjury("severe brain injury", {
      severity = "critical",
      category = "neurological",
      consciousnessImpact = 0.9,
    })
  )
  local triage = immediate:getTriageAssessment()
  assertEqual(triage.category, "immediate")
  assertEqual(triage.color, "red")
end)

test("derives game-agent capability multipliers", function()
  local body = human.getHumanBody({ profile = "extended", seed = 1010 })
  body:applyInjury(
    "rightHand",
    customInjury("tendon rupture", {
      severity = "severe",
      category = "tendon",
      functionLoss = 0.8,
    })
  )
  body:applyInjury(
    "rightLeg",
    customInjury("leg fracture", {
      severity = "severe",
      category = "fracture",
      functionLoss = 0.7,
    })
  )
  local effects = body:getGameplayEffects()
  assertTrue(effects.movementSpeedMultiplier < 1)
  assertTrue(effects.aimStabilityMultiplier < 1)
  assertFalse(effects.canSprint)
end)

test("queries injuries and produces a prognosis", function()
  local body = human.getHumanBody({ seed = 1011 })
  local first = body:applyInjury(
    "head",
    customInjury("concussion", {
      severity = "moderate",
      category = "neurological",
    })
  )
  body:applyInjury(
    "torso",
    customInjury("internal bleed", {
      severity = "critical",
      category = "organ",
      isBleeding = true,
      bleedingType = "internal",
      bleedingRate = 50,
    })
  )
  assertEqual(body:getInjuryById(first.id).name, "concussion")
  assertEqual(#body:findInjuries({ severity = "critical" }), 1)
  assertEqual(#body:findInjuries({ category = "neurological" }), 1)
  local prognosis = body:getPrognosis()
  assertTrue(prognosis.requiresAdvancedCare)
  assertEqual(prognosis.trend, "deteriorating")
  assertTrue(#prognosis.threats > 0)
end)

test("records a filterable event history", function()
  local body = human.getHumanBody({ seed = 1012 })
  local injury = body:applyInjury(
    "leftArm",
    customInjury("cut", {
      isBleeding = true,
      bleedingRate = 10,
    })
  )
  body:applyTreatment("direct_pressure", injury.id)
  body:advanceTime(2, { allowDeath = false })
  assertTrue(#body:getHistory() >= 3)
  assertEqual(#body:getHistory({ type = "treatment" }), 1)
  assertEqual(#body:getHistory({ limit = 1 }), 1)
end)

test("serializes and restores the full simulation state", function()
  local body = human.getHumanBody({ profile = "extended", seed = 1013 })
  body:setProtection("torso", { blast = 0.4 })
  body:applyTrauma({
    mechanism = "blast",
    intensity = 0.6,
    count = 2,
    allowFatal = false,
  })
  body:advanceTime(3, { allowDeath = false })
  local restored = human.restoreHumanBody(body:toTable(), { seed = 9999 })
  assertEqual(restored.clockMinutes, 3)
  assertEqual(restored:getSummary().totalInjuries, body:getSummary().totalInjuries)
  assertEqual(restored:getProtection("torso").blast, 0.4)
  assertEqual(#restored:getTraumaEvents(), 1)
  assertEqual(#restored:getHistory(), #body:getHistory())
  assertEqual(restored:getPhysiology().bloodLossPercent, body:getPhysiology().bloodLossPercent)
end)

test("can die from untreated physiological deterioration", function()
  local deathCallbacks = 0
  local body = human.getHumanBody({
    seed = 1014,
    onDeath = function()
      deathCallbacks = deathCallbacks + 1
    end,
  })
  body:applyInjury(
    "leftLeg",
    customInjury("catastrophic hemorrhage", {
      severity = "critical",
      category = "vascular",
      isBleeding = true,
      bleedingRate = 250,
    })
  )
  local progress = body:advanceTime(10)
  assertTrue(progress.died)
  assertFalse(body.isAlive)
  assertContains(body.causeOfDeath, "blood loss")
  assertEqual(deathCallbacks, 1)
end)

test("emits advanced lifecycle callbacks", function()
  local counts = { trauma = 0, treatment = 0, progress = 0 }
  local body = human.getHumanBody({
    seed = 1015,
    onTrauma = function()
      counts.trauma = counts.trauma + 1
    end,
    onTreatment = function()
      counts.treatment = counts.treatment + 1
    end,
    onProgress = function()
      counts.progress = counts.progress + 1
    end,
  })
  local event = body:applyTrauma({
    mechanism = "sharp",
    intensity = 0.4,
    count = 1,
    bodyParts = { "leftArm" },
    allowFatal = false,
  })
  body:applyTreatment("analgesia")
  body:advanceTime(1, { allowDeath = false })
  assertEqual(#event.injuries, 1)
  assertEqual(counts.trauma, 1)
  assertEqual(counts.treatment, 1)
  assertEqual(counts.progress, 1)
end)

test("includes physiology and triage in advanced reports", function()
  local body = human.getHumanBody({ seed = 1016 })
  body:applyInjury(
    "head",
    customInjury("concussion", {
      severity = "moderate",
      category = "neurological",
    })
  )
  local report = body:getPrettyMedicalReport("Agent Seven")
  assertContains(report, "Triage")
  assertContains(report, "PHYSIOLOGY & FUNCTION")
  assertContains(report, "Overall function")
  assertContains(report, "Human Body Injury Generator v3.1.0")
end)

test("validates advanced public inputs", function()
  local body = human.getHumanBody({ seed = 1017 })
  assertError(function()
    body:applyTrauma({ mechanism = "unknown" })
  end, "supported trauma mechanism")
  assertError(function()
    body:applyTreatment("unknown")
  end, "unknown treatment")
  assertError(function()
    body:advanceTime(-1)
  end, "at least 0")
  assertError(function()
    body:advanceTime()
  end, "minutes is required")
  assertError(function()
    body:getInjuryById(0)
  end, "positive integer")
  assertError(function()
    body:getHistory({ sinceMinutes = "recent" })
  end, "non-negative number")
end)

test("never lets a later treatment undo stabilization", function()
  local body = human.getHumanBody({ profile = "extended", seed = 2001 })
  local fracture = body:applyInjury(
    "leftLeg",
    customInjury("open tibia fracture", {
      severity = "severe",
      category = "fracture",
      isBleeding = true,
      bleedingRate = 20,
    })
  )
  assertTrue(body:applyTreatment("splint", fracture.id).applied)
  assertTrue(body:getInjuryById(fracture.id).isStabilized)
  assertTrue(body:applyTreatment("direct_pressure", fracture.id).applied)
  assertTrue(body:getInjuryById(fracture.id).isStabilized)
end)

test("rejects repeated treatment of the same injury", function()
  local body = human.getHumanBody({ seed = 2002 })
  local fracture = body:applyInjury(
    "rightLeg",
    customInjury("femur fracture", {
      severity = "critical",
      category = "fracture",
      functionLoss = 0.9,
    })
  )
  assertTrue(body:applyTreatment("splint", fracture.id).applied)
  local second = body:applyTreatment("splint", fracture.id)
  assertFalse(second.applied)
  assertEqual(second.reason, "already applied")
  assertEqual(body:getInjuryById(fracture.id).functionLoss, 0.7)
  assertEqual(#body:getInjuryById(fracture.id).treatments, 1)
end)

test("escalates bleeding recommendations instead of repeating them", function()
  local body = human.getHumanBody({ seed = 2003 })
  local wound = body:applyInjury(
    "torso",
    customInjury("deep torso laceration", {
      severity = "moderate",
      category = "laceration",
      isBleeding = true,
      bleedingRate = 15,
      hemostasisHalfLifeMinutes = false,
    })
  )
  local function firstFor(injuryId)
    for _, recommendation in ipairs(body:getTreatmentRecommendations()) do
      if recommendation.injuryId == injuryId then
        return recommendation.treatment
      end
    end
  end
  assertEqual(firstFor(wound.id), "direct_pressure")
  body:applyTreatment("direct_pressure", wound.id)
  assertEqual(firstFor(wound.id), "pressure_bandage")
  body:applyTreatment("pressure_bandage", wound.id)
  assertEqual(firstFor(wound.id), nil)
end)

test("keeps tourniquets on limbs and makes them hurt", function()
  local body = human.getHumanBody({ seed = 2004 })
  local shoulder = body:applyInjury(
    "leftShoulder",
    customInjury("axillary wound", {
      severity = "severe",
      category = "vascular",
      isBleeding = true,
      bleedingRate = 40,
    })
  )
  assertFalse(body:applyTreatment("tourniquet", shoulder.id).applied)
  local recommendations = body:getTreatmentRecommendations()
  assertEqual(recommendations[1].treatment, "wound_packing")

  local arm = body:applyInjury(
    "rightArm",
    customInjury("brachial wound", {
      severity = "severe",
      category = "vascular",
      isBleeding = true,
      isInPain = true,
      painScore = 6,
      bleedingRate = 40,
    })
  )
  assertTrue(body:applyTreatment("tourniquet", arm.id).applied)
  assertEqual(body:getInjuryById(arm.id).painRelief, -1)
end)

test("still recommends decontamination after a burn dressing", function()
  local body = human.getHumanBody({ seed = 2005 })
  local burn = body:applyInjury(
    "leftArm",
    customInjury("chemical arm burn", {
      severity = "severe",
      category = "chemical",
      isInPain = true,
    })
  )
  body:applyTreatment("burn_dressing", burn.id)
  local found = false
  for _, recommendation in ipairs(body:getTreatmentRecommendations()) do
    if recommendation.treatment == "decontamination" then
      found = true
    end
  end
  assertTrue(found)
end)

test("does not recommend treatment for bleeding that cannot be treated", function()
  local body = human.getHumanBody({ seed = 2006 })
  body:applyInjury("torso", customInjury("ooze", { isBleeding = true, bleedingRate = 0 }))
  for _, recommendation in ipairs(body:getTreatmentRecommendations()) do
    assertTrue(recommendation.injuryId == nil, "unexpected " .. recommendation.treatment)
  end
end)

test("restores treatment effects exactly from a snapshot", function()
  local body = human.getHumanBody({ seed = 2007 })
  local chest = body:applyInjury(
    "torso",
    customInjury("penetrating chest wound", {
      severity = "critical",
      category = "penetrating",
      isInPain = true,
      painScore = 9,
      respiratoryImpact = 0.6,
    })
  )
  local arm = body:applyInjury(
    "leftArm",
    customInjury("radial fracture", {
      severity = "severe",
      category = "fracture",
      isInPain = true,
      painScore = 8,
    })
  )
  body:applyTreatment("chest_seal", chest.id)
  body:applyTreatment("splint", arm.id)
  body:applyTreatment("iv_fluids", nil, { amount = 400 })
  body:advanceTime(5, { allowDeath = false })

  local restored = human.restoreHumanBody(body:toTable())
  local before = body:getPhysiology()
  local after = restored:getPhysiology()
  for _, field in ipairs({
    "oxygenSaturation",
    "respiratoryRate",
    "heartRate",
    "systolicPressure",
    "painScore",
    "currentBloodVolumeMl",
  }) do
    assertEqual(after[field], before[field], field)
  end
  assertEqual(restored:getInjuryById(chest.id).respiratoryRecovery, 0.28)
  assertEqual(restored:getInjuryById(arm.id).painRelief, 1)
  assertFalse(restored:applyTreatment("splint", arm.id).applied)
end)

test("gives a deceased subject no vitals, function, or care plan", function()
  local body = human.getHumanBody({ seed = 2008 })
  body:applyInjury("neck", customInjury("fatal wound", { isFatal = true }))
  local physiology = body:getPhysiology()
  assertEqual(physiology.heartRate, 0)
  assertEqual(physiology.systolicPressure, 0)
  assertEqual(physiology.respiratoryRate, 0)
  assertEqual(physiology.oxygenSaturation, 0)
  assertEqual(physiology.consciousness, "unresponsive")
  assertEqual(physiology.status, "deceased")

  local functional = body:getFunctionalStatus()
  assertFalse(functional.canWalk)
  assertFalse(functional.followsCommands)
  local effects = body:getGameplayEffects()
  assertEqual(effects.movementSpeedMultiplier, 0)
  assertEqual(effects.aimStabilityMultiplier, 0)
  assertFalse(effects.canFight)

  assertEqual(#body:getTreatmentRecommendations(), 0)
  local treatment = body:applyTreatment("oxygen")
  assertFalse(treatment.applied)
  assertEqual(treatment.reason, "subject is dead")
  assertTrue(body:applyTreatment("oxygen", nil, { allowAfterDeath = true }).applied)
  assertContains(body:getPrettyMedicalReport("Casualty"), "HR: 0 bpm | BP: 0/0")

  body:revive(true)
  assertTrue(body:getPhysiology().heartRate > 0)
  assertTrue(body:getFunctionalStatus().canWalk)
end)

test("stops minor bleeding naturally over time", function()
  local body = human.getHumanBody({ seed = 2009 })
  local cut = body:applyInjury(
    "leftArm",
    customInjury("small cut", { severity = "minor", isBleeding = true })
  )
  local progress = body:advanceTime(60 * 48)
  assertFalse(progress.died)
  assertTrue(body.isAlive)
  assertFalse(body:getInjuryById(cut.id).isBleeding)
  assertEqual(progress.bleedingStopped[1], cut.id)
  assertTrue(progress.physiology.bloodLossPercent < 1)
  assertEqual(#body:getHistory({ type = "hemostasis" }), 1)
end)

test("keeps critical bleeding going until it is treated", function()
  local body = human.getHumanBody({ seed = 2010 })
  local wound = body:applyInjury(
    "rightLeg",
    customInjury("femoral wound", {
      severity = "critical",
      category = "vascular",
      isBleeding = true,
      bleedingRate = 30,
    })
  )
  body:advanceTime(30, { allowDeath = false })
  local stored = body:getInjuryById(wound.id)
  assertTrue(stored.isBleeding)
  assertEqual(body:getPhysiology().activeBleedingRate, 30)
end)

test("integrates clotting identically for one long or many short steps", function()
  local function simulate(steps)
    local body = human.getHumanBody({ seed = 2011 })
    body:applyInjury(
      "torso",
      customInjury("torso laceration", {
        severity = "severe",
        category = "laceration",
        isBleeding = true,
        bleedingRate = 22,
      })
    )
    for _ = 1, steps do
      body:advanceTime(60 / steps, { allowDeath = false })
    end
    return body.physiology.bloodLossMl
  end
  local single = simulate(1)
  local many = simulate(60)
  assertTrue(math.abs(single - many) < 0.001, single .. " vs " .. many)
  assertTrue(single < 22 * 60, "severe bleeding should slow down")
end)

test("lets subject support wear off", function()
  local body = human.getHumanBody({ seed = 2012 })
  body:applyInjury(
    "torso",
    customInjury("lung injury", {
      severity = "critical",
      category = "respiratory",
      respiratoryImpact = 0.7,
    })
  )
  local untreated = body:getPhysiology().oxygenSaturation
  local oxygen = body:applyTreatment("oxygen", nil, { durationMinutes = 20 })
  assertEqual(oxygen.durationMinutes, 20)
  assertTrue(body:getPhysiology().oxygenSaturation > untreated)
  body:advanceTime(19, { allowDeath = false })
  assertTrue(body:getPhysiology().oxygenSaturation > untreated)
  body:advanceTime(2, { allowDeath = false })
  assertEqual(body:getPhysiology().oxygenSaturation, untreated)

  body:applyTreatment("iv_fluids", nil, { amount = 800 })
  assertEqual(body.support.volumeSupport, 800)
  body:advanceTime(90, { allowDeath = false })
  assertTrue(math.abs(body.support.volumeSupport - 400) < 1)
  body:advanceTime(24 * 60, { allowDeath = false })
  assertEqual(body.support.volumeSupport, 0)
end)

test("limits combined IV fluid support", function()
  local body = human.getHumanBody({ seed = 2013 })
  assertEqual(body:applyTreatment("iv_fluids", nil, { amount = 2500 }).amount, 2500)
  local full = body:applyTreatment("iv_fluids")
  assertFalse(full.applied)
  assertEqual(full.reason, "volume support limit reached")
end)

test("reaches expectant triage when the subject stops breathing", function()
  local body = human.getHumanBody({ seed = 2014 })
  body:applyInjury(
    "neck",
    customInjury("traumatic airway swelling", {
      severity = "critical",
      category = "respiratory",
      respiratoryImpact = 0.65,
      airwayRisk = 0.9,
    })
  )
  local triage = body:getTriageAssessment()
  assertEqual(body:getPhysiology().respiratoryRate, 0)
  assertFalse(triage.isBreathing)
  assertEqual(triage.category, "expectant")
  assertEqual(triage.color, "black")
  local recommendations = body:getTreatmentRecommendations()
  assertEqual(recommendations[1].treatment, "airway_positioning")
  assertEqual(recommendations[1].reason, "Not breathing")

  assertTrue(body:applyTreatment("airway_positioning").applied)
  assertTrue(body:getPhysiology().respiratoryRate > 0)
  assertEqual(body:getTriageAssessment().category, "immediate")
end)

test("dies after prolonged respiratory arrest", function()
  local body = human.getHumanBody({ seed = 2015 })
  body:applyInjury(
    "neck",
    customInjury("airway obstruction", {
      severity = "critical",
      category = "respiratory",
      airwayRisk = 1,
    })
  )
  local first = body:advanceTime(3)
  assertFalse(first.died)
  assertEqual(first.physiology.apneaMinutes, 3)
  local second = body:advanceTime(1)
  assertTrue(second.died)
  assertContains(body.causeOfDeath, "respiratory arrest")
end)

test("formats report numbers identically on every Lua runtime", function()
  local body = human.getHumanBody({ seed = 2016 })
  local detailed = body:getPrettyMedicalReport("Formatting")
  assertContains(detailed, "HR: 72 bpm | BP: 118/76 | RR: 16 | SpO2: 98% | Pain: 0/10")
  assertContains(detailed, "Blood loss: 0% | Active bleeding: 0 mL/min")
  assertContains(detailed, "Elapsed: 0 min")
  local compact = body:generateMedicalReport()
  assertContains(compact, "VITALS   : HR 72 | BP 118/76 | RR 16 | SpO2 98% | Pain 0/10")

  body:applyInjury(
    "leftArm",
    customInjury("arm wound", {
      severity = "critical",
      isBleeding = true,
      bleedingRate = 50,
    })
  )
  body:advanceTime(1.5, { allowDeath = false })
  assertContains(body:getPrettyMedicalReport("Formatting"), "Blood loss: 1.5%")
end)

test("caps history length and answers limited queries quickly", function()
  local body = human.getHumanBody({ seed = 2017, historyLimit = 10 })
  for _ = 1, 50 do
    body:advanceTime(1, { allowDeath = false })
  end
  local history = body:getHistory()
  assertEqual(#history, 10)
  assertEqual(history[10].id, 50)
  assertEqual(history[1].id, 41)
  local latest = body:getHistory({ limit = 3 })
  assertEqual(#latest, 3)
  assertEqual(latest[1].id, 48)
  assertEqual(latest[3].id, 50)
  assertEqual(#body:getHistory({ sinceMinutes = 48 }), 3)

  local restored = human.restoreHumanBody(body:toTable())
  assertEqual(restored.historyLimit, 10)
  assertEqual(#restored:getHistory(), 10)
  local smaller = human.restoreHumanBody(body:toTable(), { historyLimit = 4 })
  assertEqual(#smaller:getHistory(), 4)

  local unlimited = human.getHumanBody({ seed = 2018, historyLimit = false })
  for _ = 1, 1100 do
    unlimited:advanceTime(1, { allowDeath = false })
  end
  assertEqual(#unlimited:getHistory(), 1100)
  assertEqual(human.getHumanBody({ seed = 2019 }).historyLimit, 1000)
  assertError(function()
    human.getHumanBody({ historyLimit = 0 })
  end, "historyLimit")
end)

test("rejects NaN and infinite random inputs", function()
  assertError(function()
    human.randomBoolean(0 / 0)
  end, "between 0 and 1")
  assertError(function()
    human.newRandom(0 / 0)
  end, "finite")
  assertError(function()
    human.newRandom(math.huge)
  end, "finite")
  assertError(function()
    human.generateInjury("arm", {
      rng = function()
        return 0 / 0
      end,
    })
  end, "[0, 1)")
end)

test("loads 3.0 snapshots with legacy support data", function()
  local body = human.getHumanBody({ seed = 2020 })
  local snapshot = body:toTable()
  snapshot.version = "3.0.0"
  snapshot.historyLimit = nil
  snapshot.support = {
    oxygenSupport = 8,
    painRelief = 0,
    volumeSupport = 750,
    airwayRecovery = 0,
    treatments = {
      { id = "oxygen", timeMinutes = 0 },
      { id = "iv_fluids", timeMinutes = 0 },
    },
  }
  local restored = human.restoreHumanBody(snapshot)
  assertEqual(restored.historyLimit, 1000)
  assertEqual(restored.support.volumeSupport, 750)
  assertEqual(restored.support.oxygenSupport, 8)
  restored:advanceTime(61, { allowDeath = false })
  assertEqual(restored.support.oxygenSupport, 0)
end)

local passed = 0
local failed = 0

for index = 1, #tests do
  local current = tests[index]
  local ok, message = xpcall(current.callback, debug.traceback)
  if ok then
    passed = passed + 1
    io.write("PASS  ", current.name, "\n")
  else
    failed = failed + 1
    io.write("FAIL  ", current.name, "\n", tostring(message), "\n")
  end
end

io.write("\n", tostring(passed), " passed, ", tostring(failed), " failed\n")
if failed > 0 then
  os.exit(1)
end
