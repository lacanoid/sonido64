10 rem time of day: ti$; print @ and plot are cbasic's own
20 input "time, hhmmss";t$:if len(t$)<>6 then 20
30 ti$=t$:print chr$(147)
40 t$=ti$:if t$=l$ then 90
50 l$=t$:print @16,11;left$(t$,2);":";mid$(t$,3,2);":";right$(t$,2);
60 s=val(right$(t$,2)):a=s*6.2831853/60
70 if s=0 then print chr$(147);
80 plot 20+sin(a)*11,11-cos(a)*11,81,7
90 get k$:if k$="" then 40
100 print chr$(147)
