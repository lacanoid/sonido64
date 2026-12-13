10 rem benchmark: the times table 30 by 30, each mod 7, added up
20 t=ti:s=0
30 for i=1 to 30:for j=1 to 30:p=i*j:s=s+p-int(p/7)*7:next:next
40 t=ti-t:print "mult";s;"in";t;"jiffies"
