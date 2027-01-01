10 rem strings back and forth, and room made for them on both sides
20 dim a$(60):for i=0 to 60:a$(i)=str$(i)+"abcdefghij":next
30 for r=1 to 40:k$="r"+str$(r):l$=k$+"/"::m$=l$+k$:for q=1 to 3:m$=m$+"x":next:k$=mid$(k$,2)
40 t=t+len(m$)+val(k$):l$=l$+m$:if left$(m$,1)<>"r" then print "bad";r;m$
50 next:print t;l$
60 e=0:for i=0 to 60:if a$(i)<>str$(i)+"abcdefghij" then e=e+1
70 next:print e
80 ::z$="":for i=1 to 200:z$=left$(z$+chr$(65+i-int(i/26)*26),100):next
90 print z$;len(z$)
100 x=1/3::y=x*3:x=-x
110 print x;y;y=1:w%=-5::w%=w%*w%
120 print w%:ti$="123456"::t$=left$(ti$,2):print len(ti$)
130 print len(t$)
