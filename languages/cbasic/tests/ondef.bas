10 for i=0 to 4:on i goto 100,200,300
20 print "none";i
30 next:goto 400
100 print "one":goto 30
200 print "two":goto 30
300 print "three":goto 30
400 for i=1 to 3:on i gosub 500,510,520:print "back";i:next
410 def fn a(x)=x*x+1:def fn b(y)=fn a(y)+fn a(y+1)*2
420 x=9:print fn a(3);fn b(2);x;fn a(fn a(1));2*fn a(x)+fn b(1)*3-(x-fn a(2))
430 z=5:def fn c(q)=q*z:print fn c(2):z=6:print fn c(2)
440 print "ab";pos(0);tab(10);pos(0):a$="k":a=4:dim b(3):b(1)=5:clr:print a$;a;b(1)
450 print fn a(2)
500 print "s1":return
510 print "s2":return
520 print "s3":return
