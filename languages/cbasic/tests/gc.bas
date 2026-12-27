10 dim a$(60),n(60):s=7
20 for r=1 to 12:for i=0 to 60
30 s=s*5+3:s=s-int(s/97)*97:n(i)=s
40 a$(i)=left$("abcdefghijklmnopqrstuvwxyz0123456789",int(s/3))+str$(s)+str$(i)
50 next:for i=0 to 60 step 3:a$(i)=a$(60-i):n(i)=n(60-i):next
60 z$=z$+str$(r):t=0:for i=0 to 60:t=t+len(a$(i))
70 if val(mid$(a$(i),int(n(i)/3)+2,len(str$(n(i)))-1))<>n(i) then print "bad";i;a$(i)
80 next:print r;t:next:print z$;a$(59)
