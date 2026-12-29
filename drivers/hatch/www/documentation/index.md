<!-- Copyright 2026 Finite Labs, LLC. Licensed under the GNU AGPL-3.0. -->

<style>
@media print {
   .noprint {
      visibility: hidden;
      display: none;
   }
   * {
        -webkit-print-color-adjust: exact;
        print-color-adjust: exact;
    }
}
</style>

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
  <!-- #ifdef DRIVERCENTRAL -->
  - [DriverCentral Cloud Setup](#drivercentral-cloud-setup)
  <!-- #endif -->
  - [Installing the Drivers](#installing-the-drivers)
  - [Driver Setup](#driver-setup)
    - [Driver Properties](#driver-properties)
    - [Driver Actions](#driver-actions)

<!-- #ifdef DRIVERCENTRAL -->

- [Developer Information](#developer-information)

<!-- #endif -->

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

<!-- #ifdef DRIVERCENTRAL -->

## DriverCentral Cloud Setup

> If you already have the
> [DriverCentral Cloud driver](https://drivercentral.io/platforms/control4-drivers/utility/drivercentral-cloud-driver/)
> installed in your project you can continue to
> [Installing the Drivers](#installing-the-drivers).

This driver suite relies on the DriverCentral Cloud driver to manage licensing
and automatic updates. If you are new to using DriverCentral you can refer to
their [Cloud Driver](https://help.drivercentral.io/407519-Cloud-Driver)
documentation for setting it up.

<!-- #endif -->

## Installing the Drivers

<!-- #ifdef DRIVERCENTRAL -->

1. Download the latest `control4-hatch.zip` from
   [DriverCentral](https://drivercentral.io/platforms/control4-drivers/audio-video/hatch).

1. Extract and install `hatch_account.c4z`. The **Hatch Sound Machine** and
   **Hatch Night Light** come with it. To use the **Hatch Volume**, install
   `hatch_volume.c4z` too.

1. Use the "Search" tab in Composer Pro to find the **Hatch** driver and add it
   to your project.

1. Select the newly added driver in the "System Design" tab. You will notice
   that the `Cloud Status` reflects the license state. If you have purchased a
   license it will show `License Activated`, otherwise `Trial Running` and
   remaining trial duration. After five minutes without an active license or
   trial the driver disconnects from Hatch and
   [`Driver Status`](#driver-status-read-only) shows `No active license`; it
   connects again as soon as a license is active.

1. You can refresh license status by selecting the "DriverCentral Cloud" driver
   in the "System Design" tab and perform the "Check Drivers" action.

   <img alt="Check Drivers" src="./images/check-drivers.png" width="300"/>

<!-- #else -->

1. Download the latest `control4-hatch.zip` from
   [Github](https://github.com/finitelabs/control4-hatch/releases/latest).

1. Extract and install `hatch.c4z`. The **Hatch Sound Machine** and **Hatch
   Night Light** come with it. To use the **Hatch Volume**, install
   `hatch_volume.c4z` too.

1. Use the "Search" tab in Composer Pro to find the **Hatch** driver and add it
   to your project.

<!-- #endif -->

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

<!-- #ifdef DRIVERCENTRAL -->

##### Cloud Status (read-only)

Displays the DriverCentral cloud license status.

<!-- #endif -->

##### Automatic Updates \[ Off | **_On_** \]

Enables or disables automatic driver updates. Default is `On`.

<!-- #ifdef DRIVERCENTRAL -->

Changing it on any Hatch, Hatch Sound Machine, Hatch Night Light or Hatch Volume
item changes it on all of them, so the drivers update together.

<!-- #endif -->

<!-- #ifndef DRIVERCENTRAL -->

##### Update Channel \[ **_Production_** | Prerelease \]

Selects which release channel automatic updates pull from. Default is
`Production`.

<!-- #endif -->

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

<!-- #ifdef DRIVERCENTRAL -->

##### Log Level \[ 0 - Fatal | 1 - Error | 2 - Warning | **_3 - Info_** | 4 - Debug \]

Sets the logging level. Default is `3 - Info`. While a Support Code has
Composer's Lua tab open, it also offers `5 - Trace` and `6 - Ultra`.

<!-- #else -->

##### Log Level \[ 0 - Fatal | 1 - Error | 2 - Warning | **_3 - Info_** | 4 - Debug | 5 - Trace | 6 - Ultra \]

Sets the logging level. Default is `3 - Info`.

<!-- #endif -->

##### Log Mode \[ **_Off_** | Print | Log | Print and Log \]

Sets the logging mode. Default is `Off`.

<!-- #ifdef DRIVERCENTRAL -->

##### Support Code

Leave it blank unless Finite Labs support gives you a code: for an hour, it
opens Composer's Lua tab to this driver and adds `5 - Trace` and `6 - Ultra` to
Log Level.

##### Cloud Monitoring \[ Disabled | **_Enabled_** \]

When Enabled, the driver sends Finite Labs a short report once an hour, and a
report of each error it hits, at most 10 a minute, so problems in the driver can
be found and fixed. Set it to Disabled to send nothing.

A report holds the controller's MAC address and OS version, the driver's name,
version, device ID and DriverCentral license status, how much memory the driver
uses, and the sizes of its largest internal tables. An error report also holds
the error message and where in the driver it happened. Before a message is sent,
anything in it that looks like a password, token, key, network address or email
address is removed.

<!-- #endif -->

### Driver Actions

<!-- #ifndef DRIVERCENTRAL -->

#### Update Drivers

Checks for and installs the latest driver versions from the configured Update
Channel.

<!-- #endif -->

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

<!-- #ifdef DRIVERCENTRAL -->

It also turns Cloud Monitoring back on, as a fresh install has it.

<!-- #endif -->

**Parameters:**

- **Are You Sure?** \[ **_No_** | Yes \] - Confirmation to reset the driver.

<!-- #ifdef DRIVERCENTRAL -->

#### Diagnostics Snapshot

Prints a report in the Lua output, and sends it to Finite Labs only while Cloud
Monitoring is Enabled.

# <span style="color:#13294C">Developer Information</span>

<p align="center">
<img alt="Finite Labs" src="./images/finite-labs-logo.png" width="400"/>
</p>

Copyright © 2026 Finite Labs LLC

All information contained herein is, and remains the property of Finite Labs LLC
and its suppliers, if any. The intellectual and technical concepts contained
herein are proprietary to Finite Labs LLC and its suppliers and may be covered
by U.S. and Foreign Patents, patents in process, and are protected by trade
secret or copyright law. Dissemination of this information or reproduction of
this material is strictly forbidden unless prior written permission is obtained
from Finite Labs LLC. For the latest information, please visit
https://drivercentral.io/platforms/control4-drivers/audio-video/hatch

<!-- #endif -->

# <span style="color:#13294C">Support</span>

<!-- #ifdef DRIVERCENTRAL -->

If you have any questions or issues integrating these drivers with Control4 or
your Hatch devices, you can contact us at
[%%SUPPORT_EMAIL%%](mailto:__SUPPORT_EMAIL__) or call/text us at
[%%SUPPORT_PHONE%%](tel:__SUPPORT_PHONE__).

<!-- #else -->

If you have any questions or issues integrating these drivers with Control4, you
can file an issue on GitHub:

https://github.com/finitelabs/control4-hatch/issues/new

<a href="https://www.buymeacoffee.com/derek.miller" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 60px !important;width: 217px !important;" ></a>

<!-- #endif -->

<!-- #embed-changelog -->
