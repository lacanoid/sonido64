10 open 15,8,15:print#15,"s0:t2":input#15,e:print e
20 open 1,8,1,"t2,s,w":cmd 1:print "in the file";1;2,3:print#1,"end":print "screen"
30 close 1:open 1,8,0,"t2,s,r"
40 get#1,a$:if st=0 then print a$;:goto 40
50 print a$;st:close 1
60 open 5,8,5,"nofile,s,r":input#15,e,a$:print e;a$:close 5
70 dim n%(3):open 2,8,2,"@0:t3,s,w":for i=0 to 3:print#2,i*7:next:close 2
80 open 2,8,2,"t3,s,r":for i=0 to 3:input#2,n%(i):print n%(i);:next:close 2
90 print:close 15:wait 162,16:wait 162,16,16:print "waited"
100 poke 785,180:poke 786,191:print usr(5);usr(-2.5)
110 input#9,a$
