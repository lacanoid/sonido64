#!/usr/bin/env python3
"""u64run.py [-H HOST] [-P PASSWORD] [--socket] [--mount-only] [--ftp-only] [--ftp-dir DIR | --no-ftp] [IMAGE]

Runs a disk image on an Ultimate 64 (or an Ultimate cartridge) over the
network: the image is uploaded and mounted on drive A, the C64 is reset, and
LOAD":*",N (N drive A's address) and RUN are typed: RUN waits in the
keyboard buffer, so the tool is done before the load starts and nothing
touches the C64 while it loads. IMAGE defaults to
build/sonido64.d81.

HOST: -H, else the environment variable U64_HOST (an IP address or a name).
PASSWORD: -P, else U64_PASSWORD, when the Ultimate has a network password.

Two ways in:
  the REST API (default; firmware 3.11 and later, the web server on):
    PUT  /v1/drives/a:set_mode  1541, 1571 or 1581, to fit the image
    POST /v1/drives/a:mount  the image's bytes; it is mounted read/write.
             The image is kept in the Ultimate's memory as drive A's
             disk, not written to its USB stick or SD card: what is saved
             to it is lost when another image is mounted or it is off.
    PUT  /v1/machine:reset
    PUT  /v1/machine:writemem the keys into the keyboard buffer ($0277, $C6)
    GET  /v1/machine:readmem  the screen, to see READY. after the load
  --socket: the Ultimate DMA service (TCP port 64, "Ultimate DMA Service"
    on in the network settings): one RUN_IMG command uploads the image,
    mounts it on drive A and loads and runs "*".

--ftp-only: only the copy by FTP (below); the C64 is not touched (make u64).

A cartridge (.crt) is copied the same way: make u64 sends KICK64's to
--ftp-dir /flash/carts.
The image is also copied by FTP to the Ultimate's SD card (--ftp-dir, else
U64_FTP_DIR, else /SD), where it stays: it can be mounted from the
Ultimate's menu later, without the network. --no-ftp skips this.

Drive A must be on. Its address is asked of the Ultimate (GET /v1/drives,
drive A's bus_id), else --drive / U64_DRIVE, else 8. LOAD":*",N loads the
disk's first file (":*" as both a 1541 and a 1581 take it; "*" alone is
"the last file" on a 1581 after a load), so on sonido64.d81 that is UBENCH.
"""
import argparse, ftplib, os, shutil, socket, subprocess, sys, tempfile, time, urllib.request, urllib.error

KEYBUF, NDX, SCREEN = 0x0277, 0x00C6, 0x0400
READY = bytes([0x12, 0x05, 0x01, 0x04, 0x19, 0x2E])   # READY. in screen codes


def rest(host, method, path, data=None, password=None, timeout=20):
    req = urllib.request.Request(f'http://{host}{path}', data=data, method=method)
    if data is not None:
        req.add_header('Content-Type', 'application/octet-stream')
    if password:
        req.add_header('X-Password', password)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def petscii(text):
    """ASCII to the PETSCII the keyboard buffer takes (capitals unshifted)."""
    return bytes(ord(c.upper()) if c != '\n' else 13 for c in text)


def type_keys(host, text, password):
    """At most 10 keys into the keyboard buffer (it holds 10): one write."""
    keys = petscii(text)
    assert len(keys) <= 10, 'the keyboard buffer holds 10'
    rest(host, 'PUT', f'/v1/machine:writemem?address={KEYBUF:04X}&data={keys.hex()}',
         password=password)
    rest(host, 'PUT', f'/v1/machine:writemem?address={NDX:04X}&data={len(keys):02X}',
         password=password)


def type_line(host, line, password, then=''):
    """A command line of any length (up to 40): written on the screen, as if
    typed, on the row under the last READY. (where the cursor is), then
    RETURN into the keyboard buffer, so the screen editor reads it from
    there; THEN after it in the buffer (up to 9 keys), typed when BASIC
    next waits for a line. The screen read as wait_ready reads it; no waiting on the C64."""
    scr = rest(host, 'GET', f'/v1/machine:readmem?address={SCREEN:04X}&length=1000',
               password=password)
    at = scr.rfind(READY)
    if at < 0:
        sys.exit(f'no READY. on the screen to type under ({len(scr)} bytes read)')
    row = at // 40 + 1
    if row > 24:
        sys.exit('READY. is on the last row')
    codes = bytes(ord(c) - 64 if 'A' <= c <= 'Z' else ord(c) for c in line.upper())
    assert len(codes) <= 40, 'the line is longer than the screen'
    print(f'{line} (on row {row})')
    rest(host, 'PUT', f'/v1/machine:writemem?address={SCREEN + 40 * row:04X}&data={codes.hex()}',
         password=password)
    back = rest(host, 'GET', f'/v1/machine:readmem?address={SCREEN + 40 * row:04X}&length={len(codes)}',
                password=password)
    if back[:len(codes)] != codes:
        sys.exit(f'the line is not on the screen (read back {back[:len(codes)].hex()})')
    type_keys(host, '\n' + then, password)


def readys(host, password):
    """How many READY. the screen shows (screen codes)."""
    scr = rest(host, 'GET', f'/v1/machine:readmem?address={SCREEN:04X}&length=1000',
               password=password)
    return scr.count(READY)


def wait_ready(host, password, more_than, timeout, what=None):
    """Until the screen shows more than MORE_THAN READY., at most TIMEOUT
    seconds; with WHAT, says what it waits for and shows a dot every 2 s."""
    if what:
        print(f'waiting for {what} (up to {timeout} s) ', end='', flush=True)
    start = time.time()
    dots = 0
    while time.time() < start + timeout:
        try:
            if readys(host, password) > more_than:
                if what:
                    print(' done')
                return True
        except (urllib.error.URLError, OSError):
            pass
        time.sleep(0.5)
        if what and (time.time() - start) // 2 > dots:
            dots += 1
            print('.', end='', flush=True)
    if what:
        print()
    return False


def drive_a(host, password):
    """Drive A's bus address, as the Ultimate gives it, or None."""
    import json
    try:
        d = json.loads(rest(host, 'GET', '/v1/drives', password=password, timeout=10))
    except (urllib.error.URLError, OSError, ValueError):
        return None
    for entry in d.get('drives', []):
        a = entry.get('a') if isinstance(entry, dict) else None
        if a and a.get('enabled', True) and a.get('bus_id'):
            return int(a['bus_id'])
    return None


def run_rest(host, image, password, mount_only, drive=None):
    data = open(image, 'rb').read()
    ext = os.path.splitext(image)[1].lstrip('.').lower() or 'd64'
    mode = {'d64': '1541', 'g64': '1541', 'd71': '1571', 'g71': '1571', 'd81': '1581'}.get(ext)
    if mode:
        try:
            rest(host, 'PUT', f'/v1/drives/a:set_mode?mode={mode}', b'', password)
            print(f'{host}: drive A as a {mode}')
        except urllib.error.HTTPError as e:
            print(f'{host}: drive A not set to {mode} ({e.code}); set it in the menu if the mount fails')
    print(f'{host}: uploading {image} ({len(data)} bytes) to drive A')
    rest(host, 'POST', f'/v1/drives/a:mount?type={ext}&mode=readwrite', data, password,
         timeout=60)
    if mount_only:
        return
    print('reset')
    rest(host, 'PUT', '/v1/machine:reset', password=password)
    time.sleep(1)
    if not wait_ready(host, password, 0, 10):
        sys.exit('no READY. after the reset')
    dev = drive or drive_a(host, password) or 8
    load = f'LOAD":*",{dev}'
    # RUN waits in the keyboard buffer and is typed when the load is done:
    # nothing reads the C64's memory while it loads (a DMA read takes the
    # bus from the CPU, and the serial load is timed to the cycle).
    type_line(host, load, password, then='RUN\n')
    print('RUN, when the load is done')


def keep_file(old, image, name, c1541):
    """a copy of IMAGE with the SEQ file NAME of the image OLD in it (its path;
    None: OLD has none, or it does not fit): what the user made on a disk
    that a new build replaces, CARDS' scores"""
    d = os.path.dirname(old)
    got, new = os.path.join(d, 'kept'), os.path.join(d, 'new.d81')
    run = lambda *a: subprocess.run([c1541, *a], capture_output=True, text=True)
    run('-attach', old, '-read', f'{name},s', got)
    if not os.path.exists(got) or not os.path.getsize(got):
        return None
    shutil.copy(image, new)
    run('-attach', new, '-write', got, f'{name},s')
    back = os.path.join(d, 'back')
    run('-attach', new, '-read', f'{name},s', back)
    same = os.path.exists(back) and open(back, 'rb').read() == open(got, 'rb').read()
    return new if same else None


def ftp_put(host, image, password, folder, name=None, keep=None, gone=''):
    """The image to FOLDER on the Ultimate (its FTP server), replacing one
    of the same name. The folder's case need not match (/sd finds /SD)."""
    name = name or os.path.basename(image)
    with ftplib.FTP(host, timeout=30) as f:
        f.login('user', password or '')
        try:
            f.cwd(folder)
        except ftplib.error_perm:       # each part's case found ("/flash/carts")
            f.cwd('/')
            for part in [p for p in folder.split('/') if p]:
                try:
                    f.cwd(part)
                except ftplib.error_perm:
                    found = [n for n in f.nlst() if n.strip('/').split('/')[-1].lower() == part.lower()]
                    if found:
                        f.cwd(found[0].strip('/').split('/')[-1])
                    else:               # a folder not there yet (/SD/RUN64): made
                        f.mkd(part)
                        f.cwd(part)
        with tempfile.TemporaryDirectory() as tmp:
            kept = None
            if keep:                    # the disk there: its scores kept
                old = os.path.join(tmp, 'old.d81')
                try:
                    with open(old, 'wb') as fh:
                        f.retrbinary(f'RETR {name}', fh.write)
                    kept = keep_file(old, image, keep, os.environ.get('C1541', 'c1541'))
                except ftplib.error_perm:
                    pass                # (none there yet)
                except (ftplib.Error, OSError) as e:
                    sys.exit(f'{host}: {name} not copied, its {keep} could not be read ({e})')
            with open(kept or image, 'rb') as fh:
                f.storbinary(f'STOR {name}', fh)
        there = {n.strip('/').split('/')[-1].lower(): n for n in f.nlst()} if gone else {}
        for n in gone.lower().split():
            if n in there:
                f.delete(there[n].strip('/').split('/')[-1])
                print(f'{host}: {n} deleted')
        print(f'{host}: {name} copied to {f.pwd()}' + (f', {keep} kept' if kept else ''))


def run_socket(host, image, password, mount_only):
    data = open(image, 'rb').read()
    cmd = 0xFF0A if mount_only else 0xFF0B          # MOUNT_IMG, RUN_IMG
    n = len(data)
    with socket.create_connection((host, 64), timeout=20) as s:
        if password:
            pw = password.encode()
            s.sendall((0xFF1F).to_bytes(2, 'little') + len(pw).to_bytes(2, 'little') + pw)
            if s.recv(1) != b'\x01':
                sys.exit('the password was refused')
        print(f'{host}: sending {image} ({n} bytes), {"mount" if mount_only else "run"}')
        s.sendall(cmd.to_bytes(2, 'little') + n.to_bytes(3, 'little') + data)
        time.sleep(1)                               # let it read before closing


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[2])
    ap.add_argument('image', nargs='?', default='build/sonido64.d81')
    ap.add_argument('-H', '--host', default=os.environ.get('U64_HOST'))
    ap.add_argument('-P', '--password', default=os.environ.get('U64_PASSWORD'))
    ap.add_argument('--socket', action='store_true', help='the DMA service (port 64)')
    ap.add_argument('--drive', type=int, default=int(os.environ.get('U64_DRIVE', 0)) or None,
                    help="drive A's address (default: asked of the Ultimate, else 8)")
    ap.add_argument('--mount-only', action='store_true', help='mount, do not run')
    ap.add_argument('--ftp-dir', default=os.environ.get('U64_FTP_DIR', '/SD'),
                    help='where the image is copied to stay (default /SD)')
    ap.add_argument('--ftp-name', help='the name on the Ultimate (else the file\'s own)')
    ap.add_argument('--keep', help='with --ftp-only: this SEQ file of the disk there is kept (CARDS.SAV)')
    ap.add_argument('--gone', default='', help='with --ftp-only: these files there are deleted (names, spaces between)')
    ap.add_argument('--no-ftp', action='store_true', help='do not copy the image by FTP')
    ap.add_argument('--ftp-only', action='store_true',
                    help='only copy the image by FTP; the C64 is not touched')
    a = ap.parse_args()
    if not a.host:
        sys.exit('no host: -H HOST or U64_HOST=...')
    if a.ftp_only:
        try:
            ftp_put(a.host, a.image, a.password, a.ftp_dir, a.ftp_name, a.keep, a.gone)
        except (ftplib.Error, OSError) as e:
            sys.exit(f'{a.host}: FTP copy to {a.ftp_dir} failed ({e})')
        return
    if not a.no_ftp:
        try:
            ftp_put(a.host, a.image, a.password, a.ftp_dir, a.ftp_name)
        except (ftplib.Error, OSError) as e:
            print(f'{a.host}: FTP copy to {a.ftp_dir} failed ({e}); running it anyway')
    try:
        if a.socket:
            run_socket(a.host, a.image, a.password, a.mount_only)
        else:
            run_rest(a.host, a.image, a.password, a.mount_only, a.drive)
    except urllib.error.HTTPError as e:
        sys.exit(f'{e.code} {e.reason}: {e.read()[:200].decode(errors="replace")}')
    except (urllib.error.URLError, OSError) as e:
        sys.exit(f'{a.host}: {e}')


if __name__ == '__main__':
    main()
