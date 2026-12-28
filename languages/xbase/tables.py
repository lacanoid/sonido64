"""The example programs' tables (examples/*.xb64): made-up songs, words,
money and loans. make_disks.py writes them to disk/xbase; tests.py uses them."""
def rows(text, *kinds):
    return [[k(v) for k, v in zip(kinds, l.split(','))] for l in text.strip().split('\n')]
yes = str
TABLES = {
 'songs': ([('TITLE', 'C', 16, 0), ('TONE', 'C', 3, 0), ('TEMPO', 'N', 3, 0), ('SECS', 'N', 3, 0), ('PLAY', 'L', 1, 0)],
  rows("""Night Bus,Em,96,214,T
Paper Moon Boots,G,132,187,T
Slow Harbour,D,68,255,F
Tin Roof,A,144,162,T
Lamp Post Waltz,C,90,201,T
Radio Garden,Em,118,233,F
Sixty Four,Am,125,198,T
Left on Monday,F,104,226,F
Ferry Song,G,76,240,T
Square Wave,Am,138,175,F
Rust and Rain,Dm,84,247,F
Last Encore,A,120,305,T""", str, str, int, int, yes)),
 'words': ([('ENGLISH', 'C', 12, 0), ('SLOVENE', 'C', 12, 0), ('KNOWN', 'N', 1, 0)],
  rows("""house,hisa,0
water,voda,0
bread,kruh,0
tree,drevo,0
dog,pes,0
cat,macka,0
sun,sonce,0
moon,luna,0
sea,morje,0
mountain,gora,0
book,knjiga,0
window,okno,0
door,vrata,0
milk,mleko,0
snow,sneg,0
river,reka,0
friend,prijatelj,0
music,glasba,0
night,noc,0
day,dan,0""", str, str, int)),
 'budget': ([('DAY', 'D', 8, 0), ('KIND', 'C', 8, 0), ('AMOUNT', 'N', 8, 2), ('WHAT', 'C', 14, 0)],
  rows("""20261001,WORK,240.00,paper round
20261003,DISKS,-12.50,ten floppies
20261009,FOOD,-18.20,pizza
20261015,GAMES,-24.99,a cartridge
20261022,BOOKS,-15.00,machine code
20261102,WORK,240.00,paper round
20261104,GIFTS,-30.00,for Eva
20261111,FOOD,-9.80,ice cream
20261119,DISKS,-12.50,ten floppies
20261128,GAMES,-19.90,second hand
20261201,WORK,260.00,paper round
20261206,GIFTS,-42.00,presents
20261212,FOOD,-21.40,for a party
20261220,SOLD,55.00,the old mouse
20261222,BOOKS,-11.50,a songbook""", str, str, float, str)),
 'loans': ([('THING', 'C', 16, 0), ('WHO', 'C', 10, 0), ('DUE', 'D', 8, 0), ('BACK', 'L', 1, 0)],
  rows("""joystick,Marko,20261210,F
bicycle pump,Eva,20261219,F
the red umbrella,Tine,20261123,T
SID sound book,Nina,20270104,F
extension lead,Oto,20261215,T
tent,Lea,20261130,F
guitar tuner,Jure,20270110,F""", str, str, str, yes)),
}
