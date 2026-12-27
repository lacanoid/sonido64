10 rem the primes up to 2000, eratosthenes' way
20 rem ** fi i,j,n
30 dim f%(2000):t=ti
40 for i=2 to 2000
50 if f%(i) then 80
60 n=n+1:print i;:if i>1000 then 80
70 for j=i+i to 2000 step i:f%(j)=1:next
80 next
90 print:print n;"primes in";(ti-t)/60;"seconds"
