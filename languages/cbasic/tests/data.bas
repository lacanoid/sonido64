10 read a,b$,c,d$,e%:print a;b$;c;d$;e%
20 data 5,hello world , -2.5e3 ,"a,b:c",7
30 for i=1 to 5:read x:s=s+x:next:print s:data 1,2,3
40 data 4.5,5:print "between":data "end"
50 read z$:print z$:restore:read a:print a
60 restore:for i=1 to 11:read z$:print z$;"/";:next:print
70 dim q(3),q$(3):restore:read q(1),q$(1),q(2),q$(a-3):print q(1);q$(1);q(2);q$(2)
80 read x,y:print x;y:data ,
