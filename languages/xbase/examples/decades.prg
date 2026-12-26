* decades: how many records of each, as bars
use records
clear
? "THE COLLECTION, BY DECADE"
?
d = 1950
do while d < 2000
   count for year >= d .and. year < d + 10 to n
   if n > 0
      ? str(d,4) + "s " + replicate("*", n), n
   endif
   d = d + 10
enddo
?
count for rpm = 45 to singles
sum price to total
average price to each
? "singles:", singles, "of", reccount()
? "paid:   ", total
? "each:   ", round(each, 2)
use
