10 rem benchmark: count to 10000 in a loop
20 t=ti:s=0
30 for i=1 to 10000:s=s+1:next
40 t=ti-t
50 print "loop";s;"in";t;"jiffies"
