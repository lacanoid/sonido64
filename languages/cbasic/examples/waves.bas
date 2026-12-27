10 rem two waves down the screen: run/stop stops it
20 dim s(63):for i=0 to 63
30 s(i)=int(19*sin(i*atn(1)/8)+19.5):next
40 a=0:b=0
50 a=(a+2)and 63:b=(b+3)and 63
60 u=s(a):v=s(b):if u>v then w=u:u=v:v=w
70 print tab(u);"*";:if v>u then print tab(v);"o";
80 print:for i=1 to 300:next:goto 50
