# NETUTIL: a network utility

NETUTIL (`cmds/netutil.s`, `NETUTIL.R64` in TOOLS on the .d81; named NETWORK until 0.04) is a small network utility in the mac64 skin, as the old Mac's Network Utility (the user: "used to test and view basic things"). It talks to the network through an Ultimate's command interface, so it needs an Ultimate 64 or an Ultimate II+ with the command interface on; without one every tab says `NEEDS AN ULTIMATE WITH NETWORK`.

<img src="img/screens/netutil.png" alt="NETWORK 0.01's LOOKUP tab in VICE, against the fake Ultimate: a reverse lookup, NXDOMAIN, an address" width="640">

## The tabs

The window of [GUI.md](GUI.md#the-tab-bar-row-23-a-programs-views): the header holds the tab's buttons (RETURN does the tab's work, STOP, lit while a run goes on, CLR clears the results), rows 2-3 its fields, row 4 a line saying what it does, then the results (18 rows, a scroll bar, 400 lines kept), the tab bar, the status line (the Ultimate's address). The HOST field is shared by LOOKUP, PING, SCAN and FINGER.

| Tab (C= +) | Does |
| --- | --- |
| **INFO** (I) | asks the Ultimate (no traffic): its network target's name, the interfaces, each one's MAC, address, netmask and gateway (0.0.0.0: no link or no DHCP yet); why there is no network when there is none. Runs at the start. The DNS server is not told: LOOKUP's DNS field gets the gateway |
| **LOOKUP** (L) | a name to its addresses (A, CNAME, AAAA), an address `a.b.c.d` to its name (PTR): our own DNS question over UDP to port 53 of the DNS field's server, 3 s for the answer |
| **PING** (P) | TRIES (1-20) TCP connects to HOST:PORT, a second apart, each timed in milliseconds (CIA 2's timers); a refused connect counts (the host answered); min, avg, max. Not ICMP echo, and the time includes the Ultimate's own work and, the first time, its name lookup |
| **SCAN** (S) | a TCP connect to each port FROM-TO of one host, 2 s each at most: the open ones listed (with the usual service), then how many open, closed (refused), no answer. Only when started; STOP (RUN/STOP, the button, the close box) ends it |
| **FINGER** (F) | TCP 79: USER (none: everyone) and CR LF sent, the answer shown until the host closes, nothing comes for 15 s, or STOP |
| **WHOIS** (W) | TCP 43: QUERY sent to SERVER (`whois.iana.org`, which names the next server to ask), the same way |

**Keys**: C= + I L P S F W the tabs; CRSR up and down the field; typing (letters as lower case, SHIFT capitals), CRSR left and right, HOME, DEL edit it ([lineed.inc](GUI.md#typing-text)); RETURN runs; RUN/STOP stops a run, else quits; CLR clears; F5 and F7 a page up and down; SHIFT + RETURN or the right button the menu (the tab's work, CLEAR RESULTS, QUIT); C= + Q or the close box quit. **Mouse**: the tabs, the buttons, a field (the cursor where clicked), the scroll bar (arrows repeat, the track a page), the wheel.

## What is not possible, and why

The Ultimate's network target gives TCP and UDP sockets to named hosts, nothing lower: no raw sockets, no ICMP, no TTL, no list of sockets, no DNS command. So **traceroute** and **ICMP ping** cannot be done (PING is a TCP connect time, said on its note line), and there is no **netstat** (INFO says both). LOOKUP cannot ask the Ultimate's resolver for an address (OPEN_TCP resolves names itself and only says `84,UNRESOLVED HOST`), so it asks a DNS server itself; the server the Ultimate uses is not told.

## The commands used

Target 3 of the command interface (`common/uci.inc`, [SYS.md](SYS.md)), as in the firmware's [network_target.h](https://github.com/GideonZ/1541ultimate/blob/master/software/io/network/network_target.h) and [network_target.cc](https://github.com/GideonZ/1541ultimate/blob/master/software/io/network/network_target.cc): `$01` IDENTIFY (`ULTIMATE-II NETWORK INTERFACE V1.0`), `$02` GET_INTERFACE_COUNT, `$04` GET_NETADDR (the MAC), `$05` GET_IPADDR (12 bytes: address, netmask, gateway), `$07` OPEN_TCP and `$08` OPEN_UDP (the port low first, the host as text and a 0; the socket back), `$09` CLOSE_SOCKET, `$10` READ_SOCKET (up to 250 bytes here: a count, low first, then the bytes; `FF FF` and `02,NO DATA` when none yet, `00 00` and `01,CONNECTION CLOSED BY HOST` at the end), `$11` WRITE_SOCKET. A refused connect is `11,ERROR ON CONNECT: 104` (lwIP's errno). The handshake is uci.inc's, waited for by NETUTIL itself (`net_cmd`: the frame's work, STOP and a time out meanwhile; ABORT when stopped). uci.inc's buffer is 255 bytes here (`UCI_BUF`, now settable), so NETUTIL leaves out APP_QUITFX, whose ultapi.inc would put it in xdos64's exchange area. Which firmware first had the network target was not found; the user's U64 runs the latest. Also read: [command_intf.cc](https://github.com/GideonZ/1541ultimate/blob/master/software/io/command_interface/command_intf.cc), [ultimateii-dos-lib](https://github.com/xlar54/ultimateii-dos-lib/blob/master/src/lib/ultimate_lib.c) (its TCP listener commands are not in today's firmware).

## Testing without an Ultimate

VICE has no command interface, and nothing here touches a network. `make netfake` builds `build/netutilfake.prg` (not on the disk, `FAKE` in its title): `cmds/netutil_fake.inc` stands in for the handshake and answers each command with made-up replies after a few frames: an address 192.168.1.64, a DNS answer made from the question (a CNAME and an A for `www.*`, NXDOMAIN for `no*`, `fake.lan` for PTR), ports 22, 43, 79, 80 open (79 and 43 canned finger and whois texts, in parts with "no data" between), 81 silent, the rest refused. Seen in x64sc 3.10, PAL and NTSC, light and dark: every tab, STOP by key and by the button, the mouse on tabs, fields, buttons, the menu; the real build's no-Ultimate INFO, started from Bench and quit back to it.

<img src="img/screens/netutil_noult.png" alt="NETWORK 0.01 without an Ultimate: INFO says what it needs" width="640">
