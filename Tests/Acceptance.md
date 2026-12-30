# AmberBar release checks

The following checks cover the local M1 Pro build. Keep machine-specific test readings out of this project.

## Build and helper

- Run the controller, firmware timing, IPC, sensor and interaction checks with `./script/test.sh`. All must pass.
- Run `bash Tests/InstallTests.sh` and `bash Tests/RemovalTests.sh`. Both use disposable locations and simulated services.
- Run `./script/preview.sh build` followed by `./script/preview.sh run` from the GUI user. The signed client should alternate choices and reconnect after restart. The alternate signature should be refused.
- Compare the installed executable and helper to their approved build and check that both are owned by root. Run the monitor’s read-only `--status` diagnostic as the installing user.

## Live behavior

1. With the Mac on AC power and the battery paused, select Apple Default. Confirm the release succeeds. The actual color depends on firmware. Check again after at least 66 seconds and a relaunch.
2. Select Night Mode. Confirm the panel reports the observed color and the battery’s independent charging state. Alternate both ways at least five times without authenticating. Also test Command-1, Command-2 and Option-click. Confirm light-only writes.
3. Check the panel with light and dark appearances. Compare fan speeds, temperatures, battery and system watts to the operating system. A missing reading should become a dash. Toggle Open at login and restore the original value.
4. With the dashboard closed, run `./script/measure.sh` for 10 minutes. The app should average under 1% of one CPU. For the root helper, compare CPU time from process totals if system counters are restricted. Check for sleep prevention assertions.
5. On the next real charging cycle, verify blinking while charging and steady amber at the limit. Observe unplugged, reconnect, wake and boot without forcing a change to charging settings or interrupting other work. Keep these observations separate from tests with simulated inputs.
