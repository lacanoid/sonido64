10 rem benchmark: 100 numbers put in order, an insertion sort
20 dim a(101):n=0:a(1)=0
30 for i=1 to 100:p=i*37:a(i+1)=p-int(p/101)*101:next
40 t=ti
50 for i=3 to 101:k=a(i):j=i-1
60 if a(j)>k then a(j+1)=a(j):j=j-1:goto 60
70 a(j+1)=k:next
80 t=ti-t
90 for i=2 to 101:if a(i)=i-1 then n=n+1
100 next:print "order";n;"in";t;"jiffies"
