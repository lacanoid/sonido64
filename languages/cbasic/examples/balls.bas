10 rem balls: run/stop stops it. $d020 is hex, for the compiler only
20 rem ** fi x,y,p,i
30 dim x(7),y(7),a(7),b(7)
40 poke $d020,0:poke $d021,0:print chr$(147)
50 for i=0 to 7
60 x(i)=int(rnd(1)*38)+1:y(i)=int(rnd(1)*23)+1
70 a(i)=1:if rnd(1)<.5 then a(i)=-1
80 b(i)=1:if rnd(1)<.5 then b(i)=-1
90 next
100 t=ti
110 if ti-t<2 then 110
120 t=ti
130 for i=0 to 7:x=x(i):y=y(i)
140 poke $0400+y*40+x,32
150 x=x+a(i):y=y+b(i)
160 if x=0 or x=39 then a(i)=-a(i)
170 if y=0 or y=24 then b(i)=-b(i)
180 p=y*40+x:poke $d800+p,i+1:poke $0400+p,81
190 x(i)=x:y(i)=y:next
200 goto 110
