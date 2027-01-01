10 rem fish: sprites, sound, joy, print using (c128, 40 columns)
20 if rwindow(2)=80 then print "40 columns, please: esc x":end
30 color 0,7:color 4,7:color 5,2:scnclr:vol 9
40 for i=0 to 62:read b:poke 3584+i,b:next
50 for s=2 to 8:for i=0 to 62:poke 3584+(s-1)*64+i,peek(3584+i):next:next
60 rem the big one is yours, the small ones swim by themselves
70 sprite 1,1,8,0,1,1:movspr 1,160,140
80 for s=2 to 8:sprite s,1,s+6+(s>7)*6
90 movspr s,s*40,40+s*22:movspr s,270#s-1:next
100 char 1,4,0,"eat them: joystick 2 or cursor":char 1,0,24,"q quits"
110 t=ti:n=0:x=bump(1)
120 do
130 get k$:j=joy(2) and 15
140 if k$=chr$(29) or j=3 then movspr 1,90#6
150 if k$=chr$(157) or j=7 then movspr 1,270#6
160 if k$=chr$(145) or j=1 then movspr 1,0#4
170 if k$=chr$(17) or j=5 then movspr 1,180#4
180 x=bump(1):if (x and 1)=0 then 230
190 for s=2 to 8:if (x and 2^(s-1))=0 then 220
200 if abs(rsppos(s,1)-rsppos(1,1))>40 or rsprite(s,0)=0 then 220
210 sprite s,0:n=n+1:sound 1,4000+n*3000,12,1,2000,600
220 next
230 char 1,8,2:print using "## of 7  ####.# seconds";n,(ti-t)/60
240 loop until n=7 or k$="q"
250 movspr 1,0#0
260 if n=7 then play "v1t6o4sceg o5qc":char 1,8,4,"all seven!"
270 char 1,0,6:end
280 data 0,0,0,0,0,0,0,0,0,0,0,0,0,60,0,0,255,0,3,255,193
290 data 15,255,227,29,255,247,63,255,254,127,255,252,255,255,248
300 data 127,255,252,63,255,254,31,255,247,7,255,227,1,255,193
310 data 0,126,0,0,24,0,0,0,0,0,0,0
