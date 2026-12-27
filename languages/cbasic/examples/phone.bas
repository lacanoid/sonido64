10 rem a phone book, kept in the file phones on the disk
20 dim n$(100),t$(100):d=peek(186):if d<8 then d=8
30 open 15,d,15:open 2,d,2,"phones,s,r"
40 input#15,e,e$:if e then close 2:goto 90
50 input#2,n:if n=0 then close 2:goto 90
60 for i=1 to n:input#2,n$(i),t$(i):next
70 close 2
90 print:print "a add  f find  l list  s save  q quit"
100 get a$:if a$="" then 100
110 if a$="q" then close 15:end
120 if a$="a" then gosub 200
130 if a$="f" then input "name";f$:gosub 300
140 if a$="l" then f$="":gosub 300
150 if a$="s" then gosub 400
160 goto 90
200 if n=100 then print "full":return
210 n=n+1:input "name";n$(n):input "number";t$(n):return
300 for i=1 to n:if left$(n$(i),len(f$))<>f$ then 320
310 print n$(i);tab(20);t$(i)
320 next:return
400 print#15,"s0:phones":input#15,e
410 open 2,d,2,"phones,s,w":print#2,n
420 for i=1 to n:print#2,n$(i);",";t$(i):next:close 2
430 input#15,e,e$:print e$:return
