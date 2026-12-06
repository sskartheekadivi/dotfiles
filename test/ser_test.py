#!/usr/bin/env python3
"""Tests for `ser` with fake serial devices (pty pairs). No hardware needed.
   python3 test/ser_test.py [path/to/ser]"""
import os, pty, re, select, shutil, signal, subprocess, sys, tempfile, termios, threading, time

SER = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "home/.local/bin/ser")
T = tempfile.mkdtemp(prefix="ser-test-")
os.makedirs(T + "/dev"); os.makedirs(T + "/byid")
ENV = dict(os.environ, SER_SOCK=T + "/ser.sock", SER_STATE=T + "/state", SER_GLOBS=f"{T}/dev/ttyUSB*:{T}/dev/ttyACM*",
           SER_BYID=T + "/byid", XDG_RUNTIME_DIR=T)
fails = 0


def check(name, cond, detail=""):
    global fails
    print(("PASS  " if cond else "FAIL  ") + name + ("" if cond else f"   [{detail}]"))
    fails += 0 if cond else 1


def ser(*args, timeout=30):
    r = subprocess.run([SER, *args], env=ENV, capture_output=True, text=True, timeout=timeout)
    return r.returncode, r.stdout, r.stderr


class FakeBoard:
    """A pty acting as the device: echoes input, answers `ping`, `boot`."""
    def __init__(self, name, adapter):
        self.master, slave = pty.openpty()
        self.slave_path = os.ttyname(slave)
        self.keep = slave                     # keep the slave open until unplug so the pair survives
        tty_ = termios.tcgetattr(self.master); tty_[3] &= ~termios.ECHO; termios.tcsetattr(self.master, termios.TCSANOW, tty_)
        self.name, self.adapter, self.alive = name, adapter, True
        os.symlink(self.slave_path, f"{T}/dev/{name}")
        os.symlink(f"{T}/dev/{name}", f"{T}/byid/{adapter}")
        threading.Thread(target=self.loop, daemon=True).start()

    def say(self, s):
        try: os.write(self.master, s.encode())
        except OSError: pass

    def loop(self):
        buf = ""
        while self.alive:
            r, _, _ = select.select([self.master], [], [], 0.2)
            if not r: continue
            try: d = os.read(self.master, 1024).decode(errors="replace")
            except OSError: return
            for ch in d:
                if ch in "\r\n":
                    cmd, buf = buf.strip(), ""
                    self.say(f"\r\n{cmd}\r\n")
                    if cmd == "ping": self.say("pong\r\n=> ")
                    elif cmd == "boot":
                        self.say("U-Boot 2026.01\r\nStarting kernel ...\r\n")
                        threading.Timer(0.6, lambda: self.say("\x1b[32mWelcome\x1b[0m\r\nlogin: ")).start()
                    else: self.say("=> ")
                else: buf += ch

    def unplug(self):
        self.alive = False
        os.unlink(f"{T}/dev/{self.name}"); os.unlink(f"{T}/byid/{self.adapter}")
        os.close(self.master); os.close(self.keep)


def kill_daemon():
    for p in os.listdir("/proc"):
        if p.isdigit() and int(p) != os.getpid():
            try: cmd = open(f"/proc/{p}/cmdline", "rb").read().split(b"\0")
            except OSError: continue
            if b"daemon" in cmd and any(os.path.realpath(SER).encode() in c for c in cmd): os.kill(int(p), signal.SIGTERM)


def wait_for(pred, secs=8, step=0.2):
    end = time.time() + secs
    while time.time() < end:
        v = pred()
        if v: return v
        time.sleep(step)
    return False


def row(name):
    out = ser("list")[1]
    return next((l for l in out.splitlines() if l.split() and l.split()[0] == name), "")


def read_until(fd, pattern, secs=6):
    buf = b""; end = time.time() + secs
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.2)
        if r:
            try: buf += os.read(fd, 4096)
            except OSError: break
            if re.search(pattern, buf.decode(errors="replace")): break
    return buf.decode(errors="replace")


try:
    # -- nothing plugged in: daemon auto-starts, list is empty and friendly
    rc, out, _ = ser("list")
    check("auto-starts the daemon; empty list is friendly", rc == 0 and "no serial ports" in out, out)

    board = FakeBoard("ttyUSB9", "usb-FAKE_Adapter_1234-if00-port0")
    check("detects a new adapter", wait_for(lambda: "connected" in row("ttyUSB9")), ser("list")[1])
    check("shows the adapter id", "usb-FAKE_Adapter_1234" in row("ttyUSB9"), row("ttyUSB9"))

    rc, out, _ = ser("send", "ttyUSB9", "ping", "--until", "=> $", "--timeout", "5")
    check("send: gets the reply back", rc == 0 and "pong" in out, out)
    rc, out, _ = ser("send", "/dev/ttyUSB9", "nothing", "--idle", "0.3")
    check("send: /dev/ prefix + idle end", rc == 0 and "nothing" in out, out)

    rc, out, _ = ser("read", "ttyUSB9", "-n", "20")
    check("read: log is timestamped and ANSI-free", re.search(r"\[\d\d:\d\d:\d\d\.\d{3}\] ", out) and "pong" in out and "\x1b" not in out, out)

    waiter = subprocess.Popen([SER, "wait", "ttyUSB9", "login:", "--timeout", "10"], env=ENV, stdout=subprocess.PIPE, text=True)
    time.sleep(0.4)
    ser("send", "ttyUSB9", "boot", "--idle", "0.2", "--timeout", "1")
    check("wait: returns when the pattern shows up", waiter.wait(12) == 0 and "login:" in waiter.stdout.read())
    rc, out, err = ser("wait", "ttyUSB9", "NEVERHAPPENS", "--timeout", "1")
    check("wait: times out with exit 2", rc == 2, f"{rc} {err}")
    rc, out, _ = ser("wait", "ttyUSB9", "Welcome", "--history", "20", "--timeout", "2")
    check("wait --history: finds what already happened", rc == 0, out)

    # -- interactive session, with Claude (ser send) typing at the same time
    pid, fd = pty.fork()
    if pid == 0:
        os.execve(SER, [SER, "ttyUSB9"], ENV)
    banner = read_until(fd, r"detach")
    check("attach: banner + replay of recent output", "ttyUSB9" in banner and "Ctrl-]" in banner, banner)
    os.write(fd, b"ping\r")
    check("attach: I type, device answers", "pong" in read_until(fd, r"pong"))
    ser("send", "ttyUSB9", "from-claude", "--idle", "0.3")
    check("attach: sees what Claude sent (simultaneous access)", "from-claude" in read_until(fd, r"from-claude"))
    check("list: shows 1 client attached", re.search(r"connected\s+\d+\s+1\s", row("ttyUSB9")) is not None, row("ttyUSB9"))

    # -- unplug while attached; replug as a DIFFERENT ttyUSB number
    board.unplug()
    check("unplug: state becomes disconnected", wait_for(lambda: "disconnected" in row("ttyUSB9")), row("ttyUSB9"))
    check("unplug: attached terminal is told, stays open", "disconnected" in read_until(fd, r"disconnected"))
    rc, out, err = ser("send", "ttyUSB9", "x")
    check("send while disconnected: clear error, exit 3", rc == 3 and "disconnected" in err, f"{rc} {err}")
    board = FakeBoard("ttyUSB10", "usb-FAKE_Adapter_1234-if00-port0")
    check("replug as ttyUSB10: SAME session resumes", wait_for(lambda: "connected" in row("ttyUSB10") and "disconnected" not in row("ttyUSB10")), ser("list")[1])
    check("replug: no stale duplicate row", "ttyUSB9" not in ser("list")[1] or "ttyUSB10" in ser("list")[1] and ser("list")[1].count("usb-FAKE_Adapter_1234") == 1, ser("list")[1])
    check("replug: attached terminal sees 'connected'", "connected" in read_until(fd, r"connected"))
    os.write(fd, b"ping\r")
    check("replug: attached terminal works again without reattaching", "pong" in read_until(fd, r"pong"))
    rc, out, _ = ser("read", "ttyUSB10", "-n", "60")
    check("log continuity across the unplug", "disconnected" in out and "connected" in out and "from-claude" in out, out)
    os.write(fd, b"\x1dq")
    _, status = os.waitpid(pid, 0)
    check("Ctrl-] q detaches cleanly", os.WIFEXITED(status) and os.WEXITSTATUS(status) == 0, status)
    os.close(fd)

    # -- config + release/claim
    rc, out, _ = ser("baud", "ttyUSB10", "9600")
    speed = termios.tcgetattr(board.master)[5]
    check("baud: applied to the device", speed == termios.B9600, speed)
    ser("name", "ttyUSB10", "uboot")
    rc, out, _ = ser("send", "uboot", "ping", "--until", "pong", "--timeout", "3")
    check("alias works as a port name", rc == 0 and "pong" in out, out)
    ser("release", "uboot")
    check("release: state released", "released" in row("ttyUSB10"), row("ttyUSB10"))
    ser("claim", "uboot")
    check("claim: connected again", wait_for(lambda: "connected" in row("ttyUSB10")), row("ttyUSB10"))
    rc, out, err = ser("send", "nosuchport", "x")
    check("unknown port: helpful error listing what exists", rc != 0 and "uboot" in err, err)

    # -- daemon restart keeps baud/alias
    kill_daemon()
    time.sleep(0.5)
    check("restart: alias+baud remembered", wait_for(lambda: "uboot" in ser("list")[1] and "9600" in ser("list")[1], 8), ser("list")[1])
finally:
    kill_daemon()
    shutil.rmtree(T, ignore_errors=True)
print(f"\n{'ALL PASSED' if not fails else str(fails) + ' FAILED'}")
sys.exit(1 if fails else 0)
