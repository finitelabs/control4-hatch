<!-- Copyright 2026 Finite Labs, LLC. Licensed under the GNU AGPL-3.0. -->

<img alt="Hatch" src="./images/header.png" width="500"/>

______________________________________________________________________

# <span style="color:#13294C">Overview</span>

> DISCLAIMER: This software is neither affiliated with nor endorsed by either
> Control4 or Hatch.

This suite brings Hatch sleep devices into Control4. It controls the sound
machine and RGB night light on Hatch Rest+ and Restore devices through the Hatch
cloud, with no separate bridge or Home Assistant instance required.

The suite is split into an account driver and per-function companion drivers.
The account driver owns a single cloud connection for the whole account (Hatch
login, then AWS IoT over an MQTT-over-WebSocket link to the device shadows),
discovers the devices on the account, and exposes a connection for each device
function. The companion drivers present those functions to Control4: the sound
machine as a media service with a room audio endpoint, and the night light as a
standard light. This keeps one connection per account no matter how many devices
or rooms are involved.

# <span style="color:#13294C">Index</span>

<div style="font-size: small">

- [System Requirements](#system-requirements)
- [Included Drivers](#included-drivers)
  - [Hatch](#hatch)
  - [Hatch Sound Machine](#hatch-sound-machine)
  - [Hatch Night Light](#hatch-night-light)
  - [Hatch Volume](#hatch-volume)
- [Installer Setup](#installer-setup)
  - [Installing the Drivers](#installing-the-drivers)
  - [Driver Setup](#driver-setup)
    - [Driver Properties](#driver-properties)
    - [Driver Actions](#driver-actions)
- [Support](#support)
- [Changelog](#changelog)

</div>

# <span style="color:#13294C">System Requirements</span>

- Control4 OS 3.3+
- A Hatch account (the email and password used in the Hatch mobile app)
- One or more supported Hatch devices already set up in the Hatch app: Rest+
  (Rest+ 2nd gen / riot) and Restore

# <span style="color:#13294C">Included Drivers</span>

## Hatch

The account driver, and the driver to add first. Enter your Hatch account email
and password and it connects to the Hatch cloud, discovers the devices on the
account, and creates a connection for each device function. The sound machine
and night light drivers bind to those connections, so the account driver is the
only place credentials are entered and the only cloud connection that is opened.

**Key features:**

- One cloud connection for the whole account, shared by every device and room
- Automatic discovery of the devices on the account
- Live device state (playback, volume, light color and brightness) kept in sync
  from the Hatch device shadows
- Reconnects on its own after a network drop or controller restart

## Hatch Sound Machine

Presents one device's sound machine as a Control4 media service with its own
room audio endpoint, so it behaves like any other listening source.

**Key features:**

- Browse and play the device's sounds and favorites from the room
- Now-playing, stop, and volume in the standard Control4 listening session
- Play Sound, Play Favorite, and Stop programming commands
- Adds itself as a room audio endpoint, so no external amplifier is needed

## Hatch Night Light

Presents one device's RGB night light as a standard Control4 light (light_v2).

**Key features:**

- On, off, brightness, and full color from the light UI and from programming
- Color handled with Control4's built-in color model, so it matches the rest of
  the lighting in a project

## Hatch Volume

Presents one device's sound machine volume as a standard Control4 light
(light_v2) dimmer, where brightness is the volume percentage and the load being
on means the sound machine is playing.

**Key features:**

- Volume as a dimmer, for integrations that only understand lights. Apple Home
  has no equivalent of a media service, so this is the only way to put Hatch
  volume in front of it
- Turning it on starts a sound or favorite chosen in a property, so the button
  always plays something
- Tracks changes made in the Hatch app in both directions, with no programming

> **Note:** This is redundant in native Control4, where the Hatch Sound Machine
> already carries volume in the room's audio session. Add it only for a
> lights-only integration.

# <span style="color:#13294C">Installer Setup</span>

## Installing the Drivers

1. Download the latest `control4-hatch.zip` from
   [Github](https://github.com/finitelabs/control4-hatch/releases/latest).

1. Extract and install `hatch.c4z`. The **Hatch Sound Machine** and **Hatch
   Night Light** come with it. To use the **Hatch Volume**, install
   `hatch_volume.c4z` too.

1. Use the "Search" tab in Composer Pro to find the **Hatch** driver and add it
   to your project.

## Driver Setup

Add the Hatch account driver first and enter your account credentials. The
driver adds a **Hatch Sound Machine** and a **Hatch Night Light** for each
device and binds them.

1. Add the **Hatch** account driver to your project.
1. Enter your Hatch account **Email** and **Password**. The driver connects to
   the Hatch cloud and populates **Connection Status** and the discovered
   **Devices**.
1. The first time the account lists a device, the driver adds a **Hatch Sound
   Machine** for it and, on every model but the Rest Mini, a **Hatch Night
   Light**, and binds each to the device's connection. Each is named after the
   device, as "Nursery Sound Machine", and goes in the account driver's room;
   move it to the device's room afterwards. A companion driver bound to nothing
   that already has that name is bound again instead of adding another. The
   driver does this once for each device: a companion driver you delete isn't
   added back unless you run [`Auto Setup`](#auto-setup), and a device added to
   the account later gets its own the next time the driver connects.
1. Bind each **Hatch Sound Machine**'s `Audio End-Point` connection to the audio
   end point of the device's room, so the room can listen to it.
1. To add one by hand instead, or a **Hatch Volume**, which is never added by
   itself, install its `.c4z` from the same download, add it to the room with
   the device and bind its `Hatch Device` connection to the matching device
   connection exposed by the account driver.

Each companion driver includes its own documentation accessible from within
Composer Pro. Refer to the individual driver documentation for its property,
connection, and programming reference.

### Driver Properties

#### Cloud Settings

##### Automatic Updates \[ Off | **_On_** \]

Enables or disables automatic driver updates. Default is `On`.

##### Update Channel \[ **_Production_** | Prerelease \]

Selects which release channel automatic updates pull from. Default is
`Production`.

#### Account Settings

##### Email

Email address for your Hatch account (the one used in the Hatch mobile app).

##### Password

Password for your Hatch account.

##### Connection Status (read-only)

Displays the current status of the connection to the Hatch cloud.

##### Devices (read-only)

Lists the Hatch devices discovered on the account. Bind the companion drivers
(Hatch Sound Machine, Hatch Night Light, Hatch Volume) to these device
connections.

#### Driver Settings

##### Driver Status (read-only)

Displays the current status of the driver.

##### Driver Version (read-only)

Displays the current version of the driver.

##### Log Level \[ 0 - Fatal | 1 - Error | 2 - Warning | **_3 - Info_** | 4 - Debug | 5 - Trace | 6 - Ultra \]

Sets the logging level. Default is `3 - Info`.

##### Log Mode \[ **_Off_** | Print | Log | Print and Log \]

Sets the logging mode. Default is `Off`.

### Driver Actions

#### Update Drivers

Checks for and installs the latest driver versions from the configured Update
Channel.

#### Reconnect

Drops and re-establishes the connection to the Hatch cloud.

#### Auto Setup

Adds a **Hatch Sound Machine** and a **Hatch Night Light** for every device that
doesn't have one, as the driver does by itself for a new device, and binds them.
A companion driver bound to nothing that has the name a new one would get is
bound again instead. Run it to bring back a companion driver you deleted.

#### Reset Driver

Clears the driver's stored state and reconnects. Every device then gets its
companion drivers again, as on a new driver: a companion driver left with the
name it was given is bound again, so none is doubled.

**Parameters:**

- **Are You Sure?** \[ **_No_** | Yes \] - Confirmation to reset the driver.

# <span style="color:#13294C">Support</span>

If you have any questions or issues integrating these drivers with Control4, you
can file an issue on GitHub:

https://github.com/finitelabs/control4-hatch/issues/new

<a href="https://www.buymeacoffee.com/derek.miller" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 60px !important;width: 217px !important;" ></a>

# <span style="color:#13294C">Changelog</span>

<!--
Template for a new release entry (copy below the heading, fill in, uncomment):

## v[Version] - YYYY-MM-DD

### Added
- Added

### Fixed
- Fixed

### Changed
- Changed

### Removed
- Removed
-->

## Unreleased

### Fixed

- Fixed picking a sound or favorite on an offline Hatch turning off the TV or
  music in the room. The room now stays on what it was playing.

## v20261229 - 2026-12-29

### Added

- Added automatic setup of companion drivers, so the Hatch driver adds, names
  and binds a Hatch Sound Machine and Hatch Night Light for each new device once
  and doesn't add back one you delete.
- Added the Auto Setup action, which adds the companion drivers for every device
  that has none.

### Fixed

- Fixed a Hatch light jumping to the end of its fade when a button is held
  during it. The light now dims on from where it is and stops where the button
  is released.
- Fixed a Hatch light turning off again on a Toggle press that should turn it
  on, when it is in a load group that keeps its loads in sync.

### Changed

- Changed the Hatch driver to include the Hatch Sound Machine and Hatch Night
  Light, so one file is installed. Updating it updates its companion drivers
  too, including the Hatch Volume.

## v20261216 - 2026-12-16

### Fixed

- Fixed starting the sound machine from programming or the Hatch Volume leaving
  another source on in the room. It now takes the room, as picking it in
  Control4 does.
- Fixed lights moved to a room without a Hatch staying hidden there in a project
  with the Hatch Sound Machine.
- Fixed the Prerelease Update Channel installing an older release when a newer
  beta was out.
- Fixed Update Drivers going back to an older release after Update Channel was
  set to Production.
- Fixed a failed driver update leaving the driver file empty or cut short. The
  old driver file now stays in place.

## v20261129 - 2026-11-29

### Fixed

- Fixed the account driver's Devices help text to name the current companion
  drivers

## v20261127 - 2026-11-27

### Added

- Added Control4 load groups to the Hatch Night Light and Hatch Volume. Each
  joins a load group and follows the group's level, ramps and sync.

### Fixed

- Fixed the Hatch Night Light sometimes going to its old brightness when its
  color is changed right after its level.
- Fixed the Hatch Night Light sometimes coming on in its old color, instead of
  one set while it was turning off.

### Changed

- Changed the Hatch Night Light and Hatch Volume to show offline and keep their
  level and keypad button LEDs while the account has lost its connection to
  Hatch, or a device is offline, where they used to show off.
- Changed the Hatch Night Light and Hatch Volume to show a change in Control4 as
  soon as it is sent, and put it right within 5 seconds if Hatch does not take
  it.
- Changed the Hatch Volume to keep playing when it is turned On while it plays a
  sound, where it used to start the chosen favorite again.
- Changed the Hatch Night Light and Hatch Volume to report their brightness, and
  the Night Light its color, to Control4 as they find them after a driver
  restart or a reconnect, even when they have not changed.
- Changed the Hatch Night Light and Hatch Volume to no longer fire a change
  event in Control4 programming for a command setting the brightness or color
  they already show.
- Changed the Hatch Night Light and Hatch Volume to answer brightness queries
  with the level they last reported, also during a fade or while the device
  can't be reached.
- Changed the Hatch Night Light or Hatch Volume to show offline after it is
  bound to a different device, until the new device reports.

## v20261111 - 2026-11-11

### Fixed

- Fixed the Hatch drivers sometimes showing a light or sound as off, or at the
  wrong level, while the device was on.
- Fixed a color set while the Hatch Night Light was off turning the light on,
  and its next turn-on now comes on in that color.
- Fixed the Hatch Sound Machine sometimes turning itself off, or leaving a
  now-playing card that could not be controlled, after a driver update or
  account reconnect while it was playing.
- Fixed the Hatch companion drivers sometimes showing the account as connected
  after it lost its connection to Hatch.
- Fixed an automatic update sometimes leaving the companion drivers on the
  previous version, where they could stop responding until the next update.

### Changed

- Changed the Hatch Night Light and Hatch Volume to show off while the
  connection to Hatch is lost, and their state again once it reconnects.

### Removed

- Removed the scene, on mode, Default On and ramp options from the Hatch Night
  Light and Hatch Volume, since neither driver acted on them.

## v20260816 - 2026-08-16

### Added

- Added the Hatch Volume driver, which presents a device's volume as a dimmer
  for integrations that only control lights.
- Added a Turn On Plays property to Hatch Volume, which picks the sound or
  favorite that turning it on plays.
- Added Started Playing and Stopped Playing events to the Hatch Sound Machine,
  which also fire for playback started from the Hatch app or the device itself.
- Added Programming conditionals to the Hatch Sound Machine for whether it is
  playing, and for which sound or favorite is playing.
- Added automatic refresh of sounds and favorites when they change in the Hatch
  app, with no driver reload.
- Added normal room source behavior to the Hatch Sound Machine, so starting it
  takes the room and selecting another source stops it.

### Fixed

- Fixed a reconnect or credential change on the account driver briefly reporting
  its companion drivers as disconnected, and a deliberate stop being reported as
  a disconnect.
- Fixed the Hatch Night Light never reporting itself online, which could leave
  it grayed out and unusable in Navigator.
- Fixed stopping the sound machine turning off the whole room, which ended a
  video session in rooms with a TV.
- Fixed a second room off being sent behind the one you pressed, which could
  switch a TV with a power toggle back on.
- Fixed starting the sound machine from the device itself taking a room the TV
  was holding, which switched a TV with a power toggle back on. It now takes a
  room only when you start it from Control4.
- Fixed Hatch Volume listing favorites that share a name as identical entries,
  where choosing either one started the first. Repeats now carry their touch
  ring number, matching the Hatch app.
- Fixed the sound machine reporting its volume continuously rather than only
  when it changed, which made Programming watching the volume run constantly.
- Fixed the companion drivers showing their last known state as live, and
  reporting themselves reachable, while the account driver had no cloud
  connection or had not yet found the device.

## v20260806 - 2026-08-06

### Added

- Added the **Hatch** account driver, which signs in to the Hatch cloud, finds
  the devices on the account and shares one connection among them, reconnecting
  on its own after a network drop or controller restart.
- Added the **Hatch Sound Machine** companion, which plays a device's sounds and
  favorites as a Control4 media source in its room with no amplifier needed,
  with now playing, cover art, volume and mute.
- Added the **Hatch Night Light** companion, which presents a device's night
  light as a standard Control4 light with on and off, brightness, full color and
  Advanced Lighting Scenes.
- Added Play Sound, Play Favorite and Stop programming commands, with sound and
  favorite lists populated from the device's own catalog.
- Added cover art on the now-playing card and in the browse lists, for sounds
  and favorites.
- Added support for Rest+ and Restore, including Restore's own sounds.
