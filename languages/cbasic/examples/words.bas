10 rem guess the word: strings, data, get
20 dim w$(20):n=0
30 read a$:if a$<>"" then n=n+1:w$(n)=a$:goto 30
40 def fn r(x)=int(rnd(1)*x)+1
50 w$=w$(fn r(n)):u$="":m=8:for i=1 to len(w$):s$=s$+"-":next
60 print chr$(147):print @8,2;"guess the word";
70 print @8,6;s$;:print @8,9;"misses left";m;
80 print @8,11;"tried: ";u$;
90 get k$:if k$<"a" or k$>"z" then 90
100 for i=1 to len(u$):if mid$(u$,i,1)=k$ then k$=""
110 next:if k$="" then 90
120 u$=u$+k$:h=0
130 for i=1 to len(w$):if mid$(w$,i,1)<>k$ then 150
140 h=1:s$=left$(s$,i-1)+k$+mid$(s$,i+1)
150 next:if h=0 then m=m-1
160 if m>0 and s$<>w$ then 70
170 print @8,6;w$;:print @8,14;
180 if m then print "well done!":goto 200
190 print "next time!"
200 print:input "again (y/n)";a$:if left$(a$,1)="y" then clr:goto 20
210 data organ,violin,trumpet,clarinet,guitar,piano
220 data drum,flute,harp,accordion,cello,banjo,""
