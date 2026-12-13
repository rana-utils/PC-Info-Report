# PC Info Report

One-click PC details report: model, serial, CPU, RAM, disks, IP and MAC. Also builds an inventory CSV, one row per PC.

## Features

- Computer name, user, manufacturer, model and serial number
- Windows edition, version, build and install date
- CPU, RAM modules (type, speed), GPU, disks (SSD or HDD) and free space
- IP address, gateway, DNS and MAC for each active adapter
- Appends a row to `PC_Inventory.csv`, which is great for AMC and asset lists
- Saves next to the script (works from a pen drive), or on the Desktop if the folder is read-only

## Usage

1. Copy `PC_Info_Report.bat` to a pen drive or any folder.
2. Double-click it on each PC. A text report is saved and one row is added to `PC_Inventory.csv`.

## Requirements

- Windows 10 or 11 (most tools also work on Windows 7/8)
- PowerShell (included with Windows)
- No administrator rights needed

## Safety

- Only reads system information. Nothing is changed and nothing is sent anywhere.

## Troubleshooting

| Problem | Fix |
|---|---|
| Serial number shows a placeholder | Some custom-built PCs have no serial set in the BIOS. This is normal. |

## License

MIT
