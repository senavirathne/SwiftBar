<h1 align="center">
  <img src="docs/huawei-meter.svg" width="100%" alt="Huawei Meter for SwiftBar — live speeds and data usage in your Mac menu bar">
</h1>

<p align="center">
  <a href="https://github.com/swiftbar/SwiftBar/releases/download/v2.1.1/SwiftBar.v2.1.1.b597.zip"><img src="docs/download-swiftbar.svg" width="288" alt="Download SwiftBar 2.1.1 for macOS (build 597, ZIP)"></a>
  &nbsp;
  <a href="https://github.com/senavirathne/SwiftBar/releases/latest/download/HuaweiMeter.sh"><img src="docs/download-huawei-meter.svg" width="288" alt="Download HuaweiMeter.sh"></a>
</p>

<p align="center">
  <a href="https://github.com/swiftbar/SwiftBar/releases/latest">Latest SwiftBar release</a>
  &nbsp; · &nbsp;
  <a href="https://github.com/senavirathne/SwiftBar/releases/latest">Huawei Meter release</a>
  &nbsp; · &nbsp;
  <a href="HuaweiMeter.sh">Review the script</a>
</p>

**Huawei Meter** shows your download speed, upload speed and session usage in the Mac menu bar. Click the meter to see how much data you have left, how long you’ve been online and when your modem last reset its monthly counter.

## Get started

You’ll need **macOS 12 or later**, SwiftBar and a Huawei HiLink modem with a local HTTP dashboard. The plugin was designed for the **E3372h-320**. Available readings vary by firmware.

1. **Open your plugin folder.** In SwiftBar, choose **Open Plugin Folder…**. If you’re new to SwiftBar, [download SwiftBar 2.1.1 (ZIP)](https://github.com/swiftbar/SwiftBar/releases/download/v2.1.1/SwiftBar.v2.1.1.b597.zip), unzip it, move the app to Applications and open it. Choose an empty folder for plugins when prompted.
2. **[Download HuaweiMeter.sh](https://github.com/senavirathne/SwiftBar/releases/latest/download/HuaweiMeter.sh)** and move the file into that folder. This link downloads the script directly. Keep one copy named `HuaweiMeter.sh`.
3. **Click the meter** and choose **Open Statistics** to compare the readings with your Huawei dashboard. If the meter hasn’t appeared, choose **Refresh All** in SwiftBar.

> [!TIP]
> SwiftBar runs scripts in its plugin folder. You only need `HuaweiMeter.sh` from this repository. If you’re updating, save your custom settings before replacing the file.

## Read the meter

In the example `↓12.4  ↑1.0 Mbps  ·  1.23 GB`, the modem is downloading at 12.4 Mbps and uploading at 1.0 Mbps. The **1.23 GB** is the combined amount received and sent during this connection. The meter checks these readings about every two seconds.

| Menu item | What it shows |
| --- | --- |
| **This connection** | Data received and sent, plus time online since the modem connected. Reconnecting can reset these counters. |
| **Today** | Combined data usage and time online today. |
| **Modem month** | Data received and sent, time online, the last reset date and the day of the month when a new cycle starts. |
| **Modem total** | The modem’s cumulative usage and connection time across sessions. Clearing the modem’s statistics can reset these values. |
| **Open Statistics** | Go straight to the modem’s Statistics page to review the counters or change your data plan settings. The default address is `http://192.168.8.1/html/content.html#statistic`. |

Time online is shown as `HH:MM:SS`, with a day count for longer connections. Today’s figures, monthly counters and plan settings refresh about every 30 seconds. Like the Huawei dashboard, the meter uses 1,024 bytes per KB and 1,024 MB per GB. Speeds use decimal megabits per second.

### Monthly allowance

If your modem has a monthly limit enabled, the menu shows the percentage used and the amount remaining. For example, a 4 GB plan with a warning set at 80% might show this reading.

```text
Modem month  ·  3.50 GB  ·  09:15:00
Received 3.00 GB   /   Sent 512.00 MB
████████░░  87.5% of 4 GB
512.00 MB left  ·  80% warning reached
Last reset 2026-04-05  ·  Start day 5
```

The menu flags the warning threshold in amber. At the limit it shows **0 B left**. Beyond the limit it shows how much you’ve gone over. Huawei Meter never changes your settings or disconnects you. Your carrier’s billing dates and usage calculations may differ.

**See `Mac` before the arrows?** The modem replied without usable traffic counters. The plugin starts counting from zero on the Mac interface connected to that modem. This estimate includes local traffic. Modem history and plan details stay hidden during fallback.

## Settings

Edit your copy of `HuaweiMeter.sh` in a plain-text editor, save it and choose **Refresh All** in SwiftBar.

| Setting | When to change it |
| --- | --- |
| `MODEM_IP="192.168.8.1"` | If the dashboard has a different address, enter its private IPv4 address without `http://` or a path. Both menu links use this address. |
| `INTERVAL=2` | Set this to `5` to wait five seconds between checks. Use a positive whole number. |
| `MAC_FALLBACK=1` | Set this to `0` to show only readings reported by the modem. |

<details>
<summary><strong>Troubleshooting</strong></summary>

| What you see | What to check |
| --- | --- |
| `Huawei · —` | Choose **Open modem** and check that the dashboard loads. Verify the USB connection and `MODEM_IP`. If macOS asks for local network access, allow it for SwiftBar. |
| `Huawei · IP` | Check the `MODEM_IP` format above. Leave out the port and trailing slash. |
| `…` in a speed field | Wait for a second reading. Some modems supply only byte counts, so the plugin calculates speed from two samples. |
| No monthly allowance | Choose **Open Statistics** and check whether your modem supports a monthly limit and has one enabled. Allow 30 seconds for changes to appear. |
| HiLink error or missing totals | Some firmware restricts counters to signed-in users. The plugin uses guest access only. Leave the fallback enabled for a local estimate. |
| Still no menu item | Confirm SwiftBar is running and the file is named `HuaweiMeter.sh` in its active plugin folder. Check for an extra `.txt` extension or a duplicate download. |

For a one-time check, type `bash` followed by a space in Terminal, drag the script into the window and press Return. The script prints one reading with SwiftBar formatting and exits.

</details>

<details>
<summary><strong>Privacy and network requests</strong></summary>

Huawei Meter reads statistics over local HTTP. It sends GET requests to the configured modem only, follows no redirects and keeps guest session values in memory. It never asks for your admin password, clears counters or sends analytics.

| Local request | Purpose |
| --- | --- |
| `/api/monitoring/traffic-statistics` | Transfer rates, session counters, historical totals and connection times |
| `/api/monitoring/month_statistics` | Daily and monthly usage, connection times and last reset date |
| `/api/monitoring/start_date` | Monthly data limit, warning percentage and cycle start day when monthly counters are available |
| `/api/webserver/SesTokInfo` | Request a guest session after a HiLink API error |

The Mac fallback checks that the interface’s DHCP router matches the configured modem address before using its byte counters.

</details>

<details>
<summary><strong>Update or remove the plugin</strong></summary>

To update, note your settings, replace the script with the [latest download](https://github.com/senavirathne/SwiftBar/releases/latest/download/HuaweiMeter.sh) and reapply your changes. To remove the meter, move `HuaweiMeter.sh` out of the plugin folder. Choose **Refresh All** after either change.

</details>

<details>
<summary><strong>Test and release Huawei Meter</strong></summary>

Run `bash Tests/HuaweiMeter.test.sh` from the repository root. The tests simulate modem responses and require no network connection.

To publish a new version, update `<xbar.version>` in `HuaweiMeter.sh` and run [Release Huawei Meter](.github/workflows/release-huawei-meter.yml) on `main` from GitHub Actions. A push to `main` that changes the script and starts its commit subject with `Release Huawei Meter v` also runs the workflow. Each release attaches the script from that commit. The download links follow the latest release.

</details>

---

This fork adds Huawei Meter to [SwiftBar](https://github.com/swiftbar/SwiftBar). The SwiftBar app is unchanged.

[Original SwiftBar guide](README-SwiftBar.md) · [Plugin development](README-SwiftBar.md#creating-plugins) · [MIT license](LICENSE)
