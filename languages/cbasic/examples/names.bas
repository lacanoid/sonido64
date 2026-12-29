10 rem sorts names: input, string arrays
20 dim n$(50)
30 print "names, one by one; return alone: done"
40 a$="":print "name";n+1;:input a$
50 if a$<>"" and n<50 then n=n+1:n$(n)=a$:goto 40
60 if n<2 then 110
70 for i=2 to n:t$=n$(i):j=i-1
80 if j=0 then 100
90 if n$(j)>t$ then n$(j+1)=n$(j):j=j-1:goto 80
100 n$(j+1)=t$:next
110 print:for i=1 to n:print right$("  "+str$(i),3);"  ";n$(i):next
