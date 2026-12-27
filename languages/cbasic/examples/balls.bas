10 rem balls: 50 moves timed, then on and on: run/stop stops it
20 rem ** fi x,y,p,i
30 dim x(7),y(7),a(7),b(7)
40 poke 53280,0:poke 53281,0:print chr$(147);chr$(5);
50 for i=0 to 7
60 x(i)=int(rnd(1)*38)+1:y(i)=int(rnd(1)*22)+2
70 a(i)=1:if rnd(1)<.5 then a(i)=-1
80 b(i)=1:if rnd(1)<.5 then b(i)=-1
90 next
100 s=ti:t=ti
110 if n>=50 then if ti-t<2 then 110
120 t=ti
130 for i=0 to 7:x=x(i):y=y(i)
140 poke 1024+y*40+x,32
150 x=x+a(i):y=y+b(i)
160 if x=0 or x=39 then a(i)=-a(i)
170 if y=1 or y=24 then b(i)=-b(i)
180 p=y*40+x:poke 55296+p,i+1:poke 1024+p,81
190 x(i)=x:y(i)=y:next
200 n=n+1:if n<>50 then 110
210 print chr$(19);"50 moves:";(ti-s)/60;"seconds":goto 110
