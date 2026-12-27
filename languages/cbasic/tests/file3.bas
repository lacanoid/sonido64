10 if a then print "again";a:goto 60
20 print "first":open 15,8,15,"s0:ml":close 15
30 open 2,8,2,"ml,p,w":print#2,chr$(240)chr$(5)chr$(1)chr$(2)chr$(3);:close 2
40 a=7:b$="kept"+"!":dim q(3):q(2)=5
50 load "ml",8,1
60 print b$;q(2):print peek(1520);peek(1521);peek(1522)
70 open 2,8,2,"t4,s,w":print#2,"abc":close 2:open 2,8,2,"t4,s,r":input#2,x
