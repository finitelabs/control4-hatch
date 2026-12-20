-- The Hatch driver gives each device its Hatch Sound Machine and Hatch Night Light: by itself once for each device the
-- account lists for the first time, and for every device from Auto Setup. A Hatch Volume is never added.
--
-- Run from the driver root:
--   make test
-- or:
--   ./test/run_test.sh test_companion_setup.lua

require("c4_shim")
require("c4_local")
local T = require("testlib")
local bindings = require("lib.bindings")
local companions = require("lib.companions")
local persist = require("lib.persist")
local deferred = require("deferred")
local Api = require("hatch.api")
local Connection = require("hatch.connection")

local HERE = debug.getinfo(1, "S").source:match("@(.*[/\\])") or "./"
local MEDIA, LIGHT, VOLUME = "hatch_media.c4z", "hatch_light.c4z", "hatch_volume.c4z"
local ROOM = 40

local devices = {
  { thingName = "thing-1", name = "Nursery", product = "riot", macAddress = "02005E005301" },
  { thingName = "thing-2", name = "Den", product = "restMini", macAddress = "02005E005302" },
}

Api.fetchSounds = function()
  return deferred.new():resolve({})
end
Api.fetchSoundArtwork = function()
  return deferred.new():resolve({})
end
Api.fetchRoutines = function()
  return deferred.new():resolve({})
end
Connection.sendMqtt = function() end
Connection.start = function(self)
  self.stopped, self.connected = false, true
  self.onConnected(devices)
end
Connection.stop = function(self)
  self.stopped, self.connected = true, false
end
local configInfo = C4.GetDriverConfigInfo
function C4:GetDriverConfigInfo(section)
  if section == "minimum_os_version" then
    return "3.3.0"
  elseif section == "version" then
    return "20261220"
  end
  return configInfo(self, section)
end
function C4:GetVersionInfo()
  return { version = "3.3.0.0-res" }
end
function C4:GetUniqueMAC()
  return "02:00:5E:00:53:01"
end
function RefreshNavs() end
local status
local updateProperty = C4.UpdateProperty
function C4:UpdateProperty(name, value, ...)
  if name == "Driver Status" then
    status = value
  end
  return updateProperty(self, name, value, ...)
end

Properties["Email"] = "user@example.test"
Properties["Password"] = "test-password-not-real"
Properties["Automatic Updates"] = "Off"
Properties["Connection Status"] = ""
Properties["Driver Status"] = ""
Properties["Devices"] = ""

ShimSetDevices({ [ROOM] = { deviceName = "Bedroom", driverFileName = "roomdevice.c4i" } })
ShimSetRoom(ROOM)
ShimSetDriverFiles({ MEDIA, LIGHT, VOLUME })

--- Runs every add and timer under way to its end.
local function settle()
  for _ = 1, 30 do
    ShimAnswerAdds()
    ShimFireTimers()
    if ShimPendingAdds() == 0 and not companions.running then
      break
    end
  end
end

--- Starts the driver as Director does, which connects to the account at once.
local function start()
  ShimDofileBuild(HERE .. "../drivers/hatch/driver.lua", "oss")
  OnDriverInit()
  OnDriverLateInit("DIT_ADDED")
  settle()
end

--- The companion on a device's connection, and its driver file and name.
--- @return integer|nil id
--- @return string|nil file
--- @return string|nil name
local function companionOf(namespace, thing)
  local binding = bindings:getDynamicBinding(namespace, thing)
  local id = binding and next(C4:GetBoundConsumerDevices(C4:GetDeviceID(), binding.bindingId) or {})
  if not id then
    return nil
  end
  return id, C4:GetDevices({ DeviceIds = tostring(id) })[id].driverFileName, C4:GetDeviceDisplayName(id + 1)
end

--- @return integer
local function count(file)
  local n = 0
  for _ in pairs(C4:GetDevicesByC4iName(file) or {}) do
    n = n + 1
  end
  return n
end

T.section("A new item gives each device its companions by itself")
start()
local _, file, name = companionOf("HATCH_MEDIA", "thing-1")
T.eq("the sound machine, named after the device", { file, name }, { MEDIA, "Nursery Sound Machine" })
_, file, name = companionOf("HATCH_LIGHT", "thing-1")
T.eq("and the night light", { file, name }, { LIGHT, "Nursery Night Light" })
T.truthy("a Rest Mini gets its sound machine", companionOf("HATCH_MEDIA", "thing-2"))
T.eq("but has no night light", bindings:getDynamicBinding("HATCH_LIGHT", "thing-2"), nil)
T.eq("no Hatch Volume is added", { companionOf("HATCH_VOLUME", "thing-1"), count(VOLUME) }, { nil, 0 })
local light = companionOf("HATCH_LIGHT", "thing-1")
T.eq("in this driver's room", C4:GetDevices({ DeviceIds = tostring(light) })[light].roomId, ROOM)
T.eq("Driver Status says it is done", status, "Ready")

T.section("A companion deleted stays deleted")
C4:Unbind(light, 5002)
ShimSetDeviceHidden(light, true)
OnDriverDestroyed()
start()
T.eq("over a restart", companionOf("HATCH_LIGHT", "thing-1"), nil)
EC.Reconnect()
settle()
T.eq("and a reconnect", { companionOf("HATCH_LIGHT", "thing-1"), count(LIGHT) }, { nil, 0 })

T.section("Auto Setup gives every device its companions")
EC.Auto_Setup({})
settle()
_, file, name = companionOf("HATCH_LIGHT", "thing-1")
T.eq("the night light is back", { file, name }, { LIGHT, "Nursery Night Light" })
T.eq("and nothing else was added", { count(MEDIA), count(LIGHT) }, { 2, 1 })

T.section("A device new to the account gets its companions, and the others are left alone")
devices[#devices + 1] = { thingName = "thing-3", name = "Hall", product = "riotPlus", macAddress = "02005E005303" }
EC.Reconnect()
settle()
_, file, name = companionOf("HATCH_LIGHT", "thing-3")
T.eq("its night light", { file, name }, { LIGHT, "Hall Night Light" })
T.eq("and its sound machine only", { count(MEDIA), count(LIGHT) }, { 3, 2 })

T.section("An item updated from a version with no record adds nothing for the devices it has")
local hall = companionOf("HATCH_MEDIA", "thing-3")
C4:Unbind(hall, 6001)
ShimSetDeviceHidden(hall, true)
OnDriverDestroyed()
persist:set("CompanionsSetUp", nil)
start()
T.eq("its deleted sound machine is not added back", { companionOf("HATCH_MEDIA", "thing-3"), count(MEDIA) }, {
  nil,
  2,
})

T.section("After Reset Driver each device gets back the companions with its names")
local nursery = companionOf("HATCH_MEDIA", "thing-1")
EC.Reset_Driver({ ["Are You Sure?"] = "Yes" })
settle()
T.eq("the sound machine it had", companionOf("HATCH_MEDIA", "thing-1"), nursery)
T.truthy("the deleted one is added again", companionOf("HATCH_MEDIA", "thing-3"))
T.eq("and none is doubled", { count(MEDIA), count(LIGHT) }, { 3, 2 })

T.section("Auto Setup before the account is connected says so")
Connection.start = function(self)
  self.stopped, self.connected = false, false
end
EC.Reconnect()
EC.Auto_Setup({})
T.eq("Driver Status", status, "Connect to the Hatch account before adding companion drivers")

T.section("Auto Setup in a DriverCentral build with no license says so")
ShimDofileBuild(HERE .. "../drivers/hatch/driver.lua", "drivercentral")
local drivercentral = require("lib.drivercentral")
local licensed = drivercentral.licensed
drivercentral.licensed = function()
  return false
end
EC.Auto_Setup({})
drivercentral.licensed = licensed
T.eq("Driver Status", status, drivercentral.UNLICENSED_STATUS)

T.finish()
