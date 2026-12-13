10 rem benchmark: the primes up to 250, eratosthenes' way
20 dim f(250):t=ti:n=0
30 for i=2 to 250:f(i)=1:next
40 for i=2 to 250:if f(i)=0 then 70
50 n=n+1:if i>125 then 70
60 for j=i+i to 250 step i:f(j)=0:next
70 next
80 t=ti-t:print "sieve";n;"primes in";t;"jiffies"
