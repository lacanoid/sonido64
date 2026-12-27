10 dim x(4200),a$(40),n(40):s=7:x(4200)=1.5
20 for r=1 to 40:for i=0 to 40
30 s=s*5+3:s=s-int(s/97)*97:n(i)=s
40 a$(i)=left$("abcdefghijklmnopqrstuvwxyz0123456789",int(s/3))+str$(s)+str$(i)+right$(a$(40-i),3)
50 next:t=0:for i=0 to 40:t=t+len(a$(i))
60 if val(mid$(a$(i),int(n(i)/3)+2,len(str$(n(i)))-1))<>n(i) then print "bad";i;a$(i)
70 next:if r/8=int(r/8) then print r;t;a$(7)
80 next:for i=0 to 4499:if x(i)<>0 then print "x";i
90 next:print x(4200)
