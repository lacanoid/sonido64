10 rem memory in hex: do, getkey, dec, else (c128)
20 a=dec("0400")
30 do:scnclr
40 for l=0 to 15:print hex$(a+l*8);" ";:t$=""
50 for i=0 to 7:b=peek(a+l*8+i):print right$(hex$(b),2);" ";
60 if (b and 127)<32 then t$=t$+".":else t$=t$+chr$(b)
70 next:print t$:next:print
80 print "+ - page   g address   q ends"
90 getkey k$
100 if k$="+" and a<65280 then a=a+128
110 if k$="-" and a>127 then a=a-128
120 if k$="g" then begin:input "address (hex)";h$
130 if len(h$)>0 and len(h$)<5 then a=dec(h$):if a>65280 then a=65280
140 bend
150 loop until k$="q"
