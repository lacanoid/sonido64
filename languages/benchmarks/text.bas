10 rem benchmark: the words of a text, and those that are "the"
20 t$="the old man and the sea and the old ship":w=0:n=0
30 t=ti
40 for p=1 to 30:i=1
50 for j=i to 40:if mid$(t$,j,1)<>" " then next
60 w=w+1:if mid$(t$,i,j-i)="the" then n=n+1
70 i=j+1:if i<=40 then 50
80 next p
90 t=ti-t
100 print "text";w;"words,";n;"the, in";t;"jiffies"
