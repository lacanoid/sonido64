10 rem the mandelbrot set in whole numbers: 64 stands for 1
20 rem ** fi r,c,n,p,q
30 print chr$(147):t=ti
40 for r=0 to 23:q=int((r*2-23)*64/19)
50 for c=0 to 39:p=int(c*64/14)-134
60 x=0:y=0:n=0
70 u=int(x*x/64):v=int(y*y/64):if u+v>256 then 100
80 y=int(x*y/32)+q:x=u-v+p:n=n+1
90 if n<15 then 70
100 poke 1024+r*40+c,160
110 poke 55296+r*40+c,15-n
120 next:next
130 print (ti-t)/60;"seconds"
