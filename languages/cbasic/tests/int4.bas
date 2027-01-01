10 a=5:b%=7:c$="text":d=1.5::print a;b%;c$;d
20 ::a=a*2:b%=b%-10:c$=c$+"!":d=d/3:e=1e6:f$="new"
30 print a;b%;c$;d;e;f$
40 for i=1 to 3::for j=1 to 2:print i*j;:next j:s=s+i
50 next:print:print s;j
60 if a>5 then ::print "yes":a=1
70 if a>5 then ::print "no"
80 ::if a=1 then print "one";:gx=3
90 print gx:gosub 200:print "back"
100 ::x(3)=4:x$(2)="el":print x(3);x$(2)
110 ::def fn q(z)=z*z+1:print fn q(3)
120 ::print fn q(4);x(3);"fn a";sin(0);len(c$)
130 ab=300:abc=ab+1::print ab;abc:ab=-32768:b%=ab
140 print ab;b%:n$="":m$="full"::n$=m$:m$=""
150 print "[";n$;"][";m$;"]"
160 clr::print a;c$;"!":a=9:x(1)=2
170 print a::rem not this: goto 999
180 print::print:::print "colons"
190 end
200 ::print "in a sub";a
210 return
