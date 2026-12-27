5 rem goto 7 stays
7 gosub 100:print "goto 7";:gosub100
9 i=i+1:if i<3 then 7
11 if i=3 then goto 200
100 print i;:return
200 print:print "ok":go to 300
210 print "no"
300 end
