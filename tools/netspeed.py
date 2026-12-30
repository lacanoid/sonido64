#!/usr/bin/env python3
"""netspeed.py - the computer's half of NETSPEED (cmds/netspeed.s), the
Ultimate's network speed test. Run it (make netspeed), then NETSPEED on the
C64, and type the address shown. Ctrl+C ends it.

    python3 tools/netspeed.py [--port 6464]
    python3 tools/netspeed.py --run PRG     (make netspeed-run)

--run starts the PRG on the Ultimate at U64_HOST too (its web address, the
C64 is reset), this computer's address in it, and ends after one run.

It answers one C64 at a time, any number of runs. It only echoes bytes,
sends a fixed pattern and checks the one it gets: no files, no web."""
import argparse, os, socket, sys, time

PAGES = 64
PATTERN = bytes((i & 255) ^ (0x20 + (i >> 8)) for i in range(PAGES * 256))

def with_address(prg, address):
    """NETSPEED with the address in it: it does not ask"""
    p = prg.index(b'PRESET:') + 7
    a = address.encode('ascii')
    assert len(a) <= 40 and not any(prg[p:p + 41])
    return prg[:p] + a + prg[p + len(a):]

def my_address(to='192.0.2.1'):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect((to, 9))     # (sends nothing: which address would be used)
        return s.getsockname()[0]
    except OSError:
        return '?'
    finally:
        s.close()

def get(c, n):
    b = b''
    while len(b) < n:
        d = c.recv(n - len(b))
        if not d:
            raise ConnectionError('the C64 closed the connection')
        b += d
    return b

def serve(c, say=print):
    """one C64's run, until its Q"""
    c.settimeout(60)
    c.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    while True:
        what, n = get(c, 2)
        if what == ord('Q'):
            return
        if what == ord('E'):
            c.sendall(bytes([n]))
            continue
        if not 1 <= n <= PAGES:
            raise ConnectionError('not NETSPEED: %02X %02X' % (what, n))
        t = time.time()
        if what == ord('D'):
            c.sendall(PATTERN[:n * 256])
            if n == PAGES:
                say('  16 KB sent to the C64')
        elif what == ord('U'):
            ok = get(c, n * 256) == PATTERN[:n * 256]
            c.sendall(b'K' if ok else b'B')
            say('  %d KB from the C64 in %.2f s: %s' % (n // 4, time.time() - t, 'right' if ok else 'WRONG'))
        else:
            raise ConnectionError('not NETSPEED: %02X %02X' % (what, n))

def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--port', type=int, default=6464)
    ap.add_argument('--address', default='', help='listen on this address only (all of them)')
    ap.add_argument('--run', metavar='PRG', help='start it on the Ultimate at U64_HOST too; one run')
    o = ap.parse_args()
    host = os.environ.get('U64_HOST')
    if o.run and not host:
        sys.exit("the Ultimate's address is not set: make config, or U64_HOST=192.168.x.y make netspeed-run")
    port = o.port
    if o.run and os.environ.get('U64_TESTS') != '1':
        sys.exit('tests on the U64 are switched off (make config: Tests started from here)')
    s = socket.socket()
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind((o.address, port))
    s.listen(1)
    if o.run:
        from u64run import rest
        here = o.address or my_address(host.split(':')[0])
        print('NETSPEED: started on the C64 at %s, this computer is %s' % (host, here), flush=True)
        try:
            rest(host, 'POST', '/v1/runners:run_prg', with_address(open(o.run, 'rb').read(), here), os.environ.get('U64_PASSWORD'))
        except OSError as e:
            sys.exit('the Ultimate did not start it: %s' % e)
        s.settimeout(60)
    else:
        print('NETSPEED: on the C64: ISHOWSPEED, key N, and type   %s\n(Ctrl+C ends this.)' % (o.address or my_address()), flush=True)
    while True:
        try:
            c, a = s.accept()
        except TimeoutError:
            sys.exit('the C64 did not call within a minute: see what its screen says (this computer\'s firewall?)')
        print('a C64 at', a[0], flush=True)
        try:
            serve(c)
            print('  done', flush=True)
        except OSError as e:
            print('  ended:', e, flush=True)
        finally:
            c.close()
        if o.run:
            return

if __name__ == '__main__':
    try:
        main()
    except KeyboardInterrupt:
        print()
