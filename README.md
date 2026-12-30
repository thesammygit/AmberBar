# AmberBar

AmberBar is a native menu bar monitor for Apple silicon MacBooks with MagSafe 3. Check power draw, battery status and temperatures, then switch the charging light with one click.

## Compatibility

Requires macOS 14 or later, a MagSafe 3 cable, and a supported LED interface. Apple lists [MacBook Air models introduced in 2022 or later](https://support.apple.com/en-us/102397) and compatible MacBook Pro models. M1 MacBook Air and Intel models are outside this target.

The light was tested on an M1 Pro MacBook Pro. M2 and newer Air support is provisional. The app hides fan speeds on fanless machines and checks for the light control before installation. Simulated Air inputs are covered in tests. Physical behavior on other hardware and firmware can vary. Unmapped sensors show a dash.

## Install locally

1. Use the source folder on the target Mac with a recent Apple developer toolchain already installed (Swift 5.9 or later and a macOS 14 or newer SDK). No external packages or network calls are needed to build.
2. Open Terminal in the extracted folder. Run `bash Install.command --check` to build and test without installing. Run `bash Install.command` to install. If updating, quit AmberBar first.
3. Review the system prompt and authenticate locally to install the app and its LED helper. A fresh installation starts in Apple Default. Choose Night Mode from the panel. Switching needs no further password. The signed-in user who installed it owns the controls.
4. To start the dashboard automatically, enable **Settings → Open at login**. The light preference is independent of the dashboard.

The installer builds and ad hoc signs both components on the destination Mac. Share the source archive, not a copy of the installed app alone. Updating the signed build requires fresh authorization. The installer refuses to replace unrelated files in the same locations.

## Using the light

- Click the menu bar reading to open the panel. Choose **Apple Default** or **Night Mode**. Alternatively, Option-click the menu bar reading to switch directly. While the panel is active, Command-1 selects Apple Default and Command-2 selects Night Mode.
- Apple Default releases the light to firmware. The firmware may keep amber even after handoff.
- Night Mode uses a slow amber blink while macOS reports charging and steady amber while paused or full. A disconnected choice applies on reconnect. The light can revert during sleep or shutdown. The helper checks for resets every 30 seconds while awake and listens for power events.
- Repeated amber flashing can also indicate [a charging problem](https://support.apple.com/en-us/102372). Check the battery menu if power seems abnormal. The selected mode, observed light, and battery state are separate.
- Settings includes solid amber, off, a choice of menu bar readings, and optional Open at login. Quitting the app stops the dashboard. The service remembers the light selection. To return to normal behavior select Apple Default. To remove both, turn off Open at login, then choose Uninstall AmberBar in Settings.

## Sensor details

System power comes from the Mac's SystemLoad reading. Net flow in watts is instantaneous battery current multiplied by battery voltage. Positive means energy is entering the battery. Negative means energy is leaving it. Fan speeds are tagged by sensor number. Temperatures are means of available readings for the detected chip family. The CPU and GPU mappings use [community sensor observations](https://github.com/sebhildebrandt/macos-smc/blob/main/docs/smc-keys.md). Thermal pressure is reported by macOS. These are indicator readings, not calibrated measurements. A dash means unavailable. History is in memory for up to 15 minutes and resets on quit.

## Local build

The app uses the installed Apple toolchain and frameworks without external packages. The native helper has a fixed LED-only write interface. The app itself contains no SMC write operation. The two processes check each other's approved code signatures. Only the installing account's approved build can send light choices. The installer verifies the signed client as the local user. Neither component saves a password or changes sudo policy. Rebuilding a different binary requires a new approval before it can control the light.

- Run the deterministic checks with `./script/test.sh` and `bash Tests/InstallTests.sh`.
- Build with `./script/icon.sh`, `./script/service.sh`, then `./script/app.sh`. Check the disposable uninstaller with `bash Tests/RemovalTests.sh`.
- `./script/preview.sh build` and `./script/preview.sh run` test a separate simulated service under the current GUI user. The simulated service never calls the LED writer.
- `./script/measure-sensors.sh` compares full sampling with the collapsed power display. The hidden chart is released between openings. The default closed view skips temperature and fan probes.
- `./script/build_and_run.sh --verify` opens and checks the approved app when installed. The installed executable also accepts `--status` as a read-only diagnostic.
