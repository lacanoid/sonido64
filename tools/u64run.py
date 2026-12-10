#!/usr/bin/env python3
"""u64run.py [-H HOST] [-P PASSWORD] [--socket] [--mount-only] [IMAGE]

Runs a disk image on an Ultimate 64 (or an Ultimate cartridge) over the
network: the image is uploaded and mounted on drive A, the C64 is reset, and
LOAD"*",8 and RUN are typed. IMAGE defaults to build/sonido64.d64.

HOST: -H, else the environment variable U64_HOST (an IP address or a name).
PASSWORD: -P, else U64_PASSWORD, when the Ultimate has a network password.

Two ways in:
  the REST API (default; firmware 3.11 and later, the web server on):
    POST /v1/drives/a:mount  the image's bytes; it is mounted read/write
    PUT  /v1/machine:reset
    PUT  /v1/machine:writemem the keys into the keyboard buffer ($0277, $C6)
    GET  /v1/machine:readmem  the screen, to see READY. after the load
  --socket: the Ultimate DMA service (TCP port 64, "Ultimate DMA Service"
    on in the network settings): one RUN_IMG command uploads the image,
    mounts it on drive A and loads and runs "*".

Drive A must be on and its address is taken as 8. The disk's first file is
loaded, so on sonido64.d64 that is MB64U.
"""
import argparse, os, socket, sys, time, urllib.request, urllib.error

KEYBUF, NDX, SCREEN = 0x0277, 0x00C6, 0x0400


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
    keys = petscii(text)
    assert len(keys) <= 10, 'the keyboard buffer holds 10'
    rest(host, 'PUT', f'/v1/machine:writemem?address={KEYBUF:04X}&data={keys.hex()}',
         password=password)
    rest(host, 'PUT', f'/v1/machine:writemem?address={NDX:04X}&data={len(keys):02X}',
         password=password)


def readys(host, password):
    """How many READY. the screen shows (screen codes)."""
    scr = rest(host, 'GET', f'/v1/machine:readmem?address={SCREEN:04X}&length=1000',
               password=password)
    return scr.count(bytes([0x12, 0x05, 0x01, 0x04, 0x19, 0x2E]))


def wait_ready(host, password, more_than, timeout):
    end = time.time() + timeout
    while time.time() < end:
        try:
            if readys(host, password) > more_than:
                return True
        except (urllib.error.URLError, OSError):
            pass
        time.sleep(0.5)
    return False


def run_rest(host, image, password, mount_only):
    data = open(image, 'rb').read()
    ext = os.path.splitext(image)[1].lstrip('.').lower() or 'd64'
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
    print('LOAD"*",8')
    type_keys(host, 'LOAD"*",8\n', password)
    if not wait_ready(host, password, 1, 120):
        sys.exit('no READY. after the load (the screen changed, or a disk error)')
    print('RUN')
    type_keys(host, 'RUN\n', password)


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
    ap.add_argument('image', nargs='?', default='build/sonido64.d64')
    ap.add_argument('-H', '--host', default=os.environ.get('U64_HOST'))
    ap.add_argument('-P', '--password', default=os.environ.get('U64_PASSWORD'))
    ap.add_argument('--socket', action='store_true', help='the DMA service (port 64)')
    ap.add_argument('--mount-only', action='store_true', help='mount, do not run')
    a = ap.parse_args()
    if not a.host:
        sys.exit('no host: -H HOST or U64_HOST=...')
    try:
        (run_socket if a.socket else run_rest)(a.host, a.image, a.password, a.mount_only)
    except urllib.error.HTTPError as e:
        sys.exit(f'{e.code} {e.reason}: {e.read()[:200].decode(errors="replace")}')
    except (urllib.error.URLError, OSError) as e:
        sys.exit(f'{a.host}: {e}')


if __name__ == '__main__':
    main()
