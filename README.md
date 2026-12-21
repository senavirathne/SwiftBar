<h1 align="center">
  <img src="docs/huawei-meter.svg" width="100%" alt="Huawei Meter for SwiftBar — live speeds and data usage in your Mac menu bar">
</h1>

<p align="center">
  <a href="https://github.com/swiftbar/SwiftBar/releases/download/v2.1.1/SwiftBar.v2.1.1.b597.zip"><img src="docs/download-swiftbar.svg" width="288" alt="Download SwiftBar 2.1.1 for macOS (build 597, ZIP)"></a>
  &nbsp;
  <a href="https://raw.githubusercontent.com/senavirathne/SwiftBar/main/HuaweiMeter.sh"><img src="docs/download-huawei-meter.svg" width="288" alt="Download HuaweiMeter.sh"></a>
</p>

<p align="center">
  <a href="https://github.com/swiftbar/SwiftBar/releases/latest">Latest SwiftBar release</a>
  &nbsp; · &nbsp;
  <a href="HuaweiMeter.sh">Review the script</a>
</p>

**How much data have you used since connecting?** Huawei Meter shows your download speed, upload speed and session total in the Mac menu bar. Click the numbers for a breakdown or to open your Huawei HiLink dashboard.

The meter checks your modem about every two seconds. It runs locally with the tools built into macOS and needs no admin password.

## Get started

You’ll need **macOS 12 or later**, [SwiftBar](https://github.com/swiftbar/SwiftBar/releases/latest) and a Huawei HiLink modem with a local HTTP dashboard. Huawei Meter was designed for the **E3372h-320**. Available counters vary by firmware.

1. **Find your plugin folder.** In SwiftBar, choose **Open Plugin Folder…**. Installing for the first time? [Download SwiftBar 2.1.1 (ZIP)](https://github.com/swiftbar/SwiftBar/releases/download/v2.1.1/SwiftBar.v2.1.1.b597.zip), unzip it, move it to Applications and open it. Choose an empty folder for plugins when prompted.
2. **Add one file.** [Download HuaweiMeter.sh](https://raw.githubusercontent.com/senavirathne/SwiftBar/main/HuaweiMeter.sh) and move it into that folder. If your browser shows the script as text, use the [file page](HuaweiMeter.sh) and click **Download raw file**. Keep the `.sh` extension.
3. **Check the meter.** Connect your modem and start a download. Watch **↓** change, then click the meter to see the breakdown. If the meter is missing, choose **Refresh All** in SwiftBar.

> [!TIP]
> SwiftBar runs the scripts in its plugin folder. Copy only `HuaweiMeter.sh` from this fork. You can skip Xcode and the source download.

## Read the meter

The preview shows an example reading of `↓12.4  ↑1.0 Mbps  ·  1.23 GB`.

| Reading | What it tells you |
| --- | --- |
| **↓12.4** | You’re receiving 12.4 megabits per second. |
| **↑1.0 Mbps** | You’re sending 1.0 megabit per second. |
| **1.23 GB** | This connection has received 1.20 GB and sent 30 MB. Reconnecting can reset the total. |
| **Today** and **Modem month** | Click for the modem’s daily and monthly counters when available. These refresh about every 30 seconds. Your carrier’s billing cycle and rounding may differ. |

**See `Mac` before the arrows?** Your modem replied without usable counters. The plugin found the Mac interface connected to the modem and started counting there. This estimate includes local traffic and starts at zero when the fallback begins. Check your carrier’s records for your remaining allowance.

## Make it yours

Open your copy of `HuaweiMeter.sh` in a plain-text editor. Save any changes, then choose **Refresh All** in SwiftBar.

| Setting | When to change it |
| --- | --- |
| `MODEM_IP="192.168.8.1"` | If your dashboard has a different address, enter its private IPv4 address without `http://` or a path. Use the address in your browser’s address bar. |
| `INTERVAL=2` | Set this to `5` to wait five seconds between checks. Use a positive whole number. |
| `MAC_FALLBACK=1` | Set this to `0` to show only readings reported by the modem. |

<details>
<summary><strong>Troubleshooting</strong></summary>

| What you see | What to check |
| --- | --- |
| `Huawei · —` | Click the meter for details. Choose **Open modem** and check that the dashboard loads. Verify the USB connection and `MODEM_IP`. If macOS asks for local network access, allow it for SwiftBar. |
| `Huawei · IP` | Check the `MODEM_IP` format above. Leave out the port and trailing slash. |
| `…` in a speed field | Wait for a second reading. Some modems supply only byte counts, so the plugin calculates the speed from two samples. |
| HiLink error or missing totals | Some firmware restricts counters to signed-in users. The plugin uses guest access only. Leave the fallback enabled for a local estimate. |
| Still no menu item | Check that SwiftBar is running and the file is named `HuaweiMeter.sh` in its active plugin folder. Make sure your browser hasn’t appended `.txt`. |

For a one-time check, type `bash` followed by a space in Terminal, drag the script into the window and press Return. The script prints one reading with SwiftBar formatting and exits.

</details>

<details>
<summary><strong>Privacy and network requests</strong></summary>

Huawei Meter reads statistics over local HTTP. It sends GET requests to the configured modem only, follows no redirects and keeps guest session values in memory. It never asks for your admin password, changes modem settings or sends analytics.

| Local request | Purpose |
| --- | --- |
| `/api/monitoring/traffic-statistics` | Transfer rates and connection totals |
| `/api/monitoring/month_statistics` | Optional month and day totals |
| `/api/webserver/SesTokInfo` | Request a guest session after a HiLink API error |

The Mac fallback checks that the network interface’s DHCP router matches the configured modem address before using its byte counters.

</details>

<details>
<summary><strong>Update or remove the plugin</strong></summary>

To update, note your settings, replace the script and reapply your changes. To remove the meter, move `HuaweiMeter.sh` out of the plugin folder. Choose **Refresh All** after either change.

</details>

---

This fork adds Huawei Meter to [SwiftBar](https://github.com/swiftbar/SwiftBar). The SwiftBar app is unchanged. The plugin has been tested with simulated modem responses. Testing on a physical Mac and E3372h-320 is still needed.

[Original SwiftBar guide](README-SwiftBar.md) · [Plugin development](README-SwiftBar.md#creating-plugins) · [MIT license](LICENSE)
