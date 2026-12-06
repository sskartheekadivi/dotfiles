---
name: serial-console
description: Read from and type into the user's serial consoles (UART on /dev/ttyUSB*, /dev/ttyACM*) — boot logs, U-Boot / Linux / Zephyr shells, board bring-up. Use when the user mentions a serial port, UART, console output, ttyUSB, ttyACM, a U-Boot prompt, or asks what a board printed or to run a command on it. Uses the `ser` command, which works at the same time as the user's own terminal.
---

# Serial consoles with `ser`

A background daemon owns every serial port, logs everything it prints (even when nobody is watching), and lets
several clients attach at once. The user may be attached in their own terminal right now: **they see what you send**.

```
ser list [--json]                     ports, state (connected / disconnected / released / busy / no-permission), baud, clients
ser read  PORT -n 60                  last lines of the log (timestamped, ANSI stripped). Boot output from before you asked is here.
ser send  PORT 'cmd'                  types the line + Enter, prints what comes back until the output goes quiet
ser send  PORT 'boot' --until 'login:' --timeout 90      ...or until a regex matches (exit 2 on timeout)
ser wait  PORT 'REGEX' --timeout 60 [--history 50]       block until it shows up in new output (or in the last 50 lines)
ser send  PORT -e '\x03' --no-eol     send raw bytes (Ctrl-C = \x03) without Enter
ser break PORT                        serial BREAK (magic sysrq: then `ser send PORT -e 'h' --no-eol`)
```
PORT is `ttyUSB0`, `/dev/ttyUSB0`, an alias (`ser name ttyUSB0 uboot`), or part of the adapter's serial id.

## How to work
1. `ser list` first. Don't guess port names. If nothing is `connected`, say so; don't loop.
2. Look before you type: `ser read PORT -n 30` shows what state the board is in (U-Boot `=>`, a login prompt, a panic…).
3. Send one command at a time and read the answer. Use `--until` with the prompt regex (`'=> $'`, `'# $'`, `'login: $'`) for slow commands.
4. After a reset/power-cycle the board prints a lot: use `ser wait PORT 'REGEX'`, not sleeps.
5. A `disconnected` port comes back by itself when the adapter is replugged (same session, same log). `ser wait` for it, or tell the user.

## Ask the user first
Anything destructive or irreversible on the target: `saveenv`, `mmc write`, `sf erase/write`, `nand erase`, `fuse`/OTP, `dd`, `mkfs`,
`reboot`/`reset`/`poweroff`, changing boot targets, or sending data that could brick the board. Reading is always fine.
Never type passwords you weren't given.

## Flashing tools need the device
`ser release PORT` frees it (esptool, uniflash, dfu tools…); `ser claim PORT` takes it back. Tell the user when you do this.
