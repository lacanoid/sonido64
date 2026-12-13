10 rem benchmark: the screen filled with balls, one at a time
20 t=ti
30 for y=0 to 24:for x=0 to 39:a=y*40+x:c=x+y:poke 1024+a,81:poke 55296+a,1+c-int(c/15)*15:next:next
40 t=ti-t:print chr$(19);:for k=1 to 23:print:next
50 print "fill 1000 in";t;"jiffies"
