10 open 15,8,15,"s0:t1":input#15,e,e$,t,s:print e;e$;t;s:close 15
20 open 2,8,2,"t1,s,w":print st
30 for i=1 to 5:print#2,i;i*1.5;-i:next
40 print#2,"hello";",";"a b",7;tab(20);"x";spc(3);"y"
50 print#2:print#2,chr$(34);"q,r";chr$(34);",z"
60 close 2
70 open 3,8,3,"t1,s,r":for i=1 to 5:input#3,a$:print a$;len(a$);st:next
80 input#3,a$,b$:print "[";a$;"]";"[";b$;"]"
90 input#3,a$,b$:print a$;"/";b$;st
100 close 3:open 4,8,4,"t1,s,r"
110 for i=1 to 24:get#4,a$:print asc(a$+chr$(0));:next:print
120 input#4,x$:print x$;st:close 4
130 print "done"
