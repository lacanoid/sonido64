10 a$="hello":b$="world":c$=a$+", "+b$+"!":print c$;len(c$)
20 print left$(c$,3);"/";right$(c$,4);"/";mid$(c$,4,3);"/";mid$(c$,8);"/"
30 print left$(a$,0);"-";left$(a$,99);"-";right$(a$,99);"-";mid$(a$,9);"-";mid$(a$,5,9)
40 print asc(a$);asc("a"+b$);chr$(65)+chr$(66)+"c";str$(12)+str$(-3.5)+"*"
50 print val("12")+val("-3.5e2")+val("abc")+val("");val(" 7 8x");val(".5")
60 print a$<b$;a$>b$;a$=b$;a$="hello";a$<>b$;"ab"<"abc";"b">"abc";""="";""<"a"
70 if a$="hello" then print "yes"
80 if a$+b$="helloworld" and len(a$)=5 then print "both"
90 d$=a$:a$="new":print d$;a$:a$=a$+a$+a$:print a$;len(a$)
100 for i=1 to 5:e$=e$+chr$(64+i)+str$(i):next:print e$;len(e$)
110 a$=a$:a$=mid$(a$,2,4):print a$:x$=(a$+"("+(b$+")")):print x$
120 print len(str$(1/3));str$(1e10);val(str$(1/3))*3
130 print a$ b$ "lit" 5 chr$(42) "x"+"y" "p"="p"
140 e$="":for i=1 to 255:e$=e$+"q":next:print len(e$);right$(e$,2)
