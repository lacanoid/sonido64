10 rem kaleido: a line wanders, seven mirrors follow. a drawing program:
20 rem make "kal", bye, run"kal. space: new picture, q: the end
30 dim x(47),y(47),u(47),v(47)
40 color 0,1:color 4,1:color 1,8:graphic 1,1
50 x=20:y=70:u=95:v=10:a=3:b=2:c=-2:d=-3:p=0:n=0
60 do
70 h=x(p):i=y(p):j=u(p):k=v(p):m=0:if n>47 then gosub 200
80 x(p)=x:y(p)=y:u(p)=u:v(p)=v
90 h=x:i=y:j=u:k=v:m=1:gosub 200
100 x=x+a:if x<0 or x>99 then a=-a:x=x+a
110 y=y+b:if y<0 or y>99 then b=-b:y=y+b
120 u=u+c:if u<0 or u>99 then c=-c:u=u+c
130 v=v+d:if v<0 or v>99 then d=-d:v=v+d
140 p=p+1:if p>47 then p=0
150 n=n+1:get k$
160 if k$=" " then graphic 1,1:n=0:p=0:a=rnd(1)*4+1:b=rnd(1)*4+1:color 1,int(rnd(1)*14)+2
170 loop until k$="q"
180 graphic 0:print n;"steps":end
200 rem one line, eight times
210 draw m,160+h,100+i to 160+j,100+k:draw m,160-h,100+i to 160-j,100+k
220 draw m,160+h,100-i to 160+j,100-k:draw m,160-h,100-i to 160-j,100-k
230 draw m,160+i,100+h to 160+k,100+j:draw m,160-i,100+h to 160-k,100+j
240 draw m,160+i,100-h to 160+k,100-j:draw m,160-i,100-h to 160-k,100-j
250 return
