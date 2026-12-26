* guess: a number, 1 to 100
clear
? "I think of a number, 1 to 100."
wait "press a key to begin"
t = time()
n = val(substr(t,7,2)) * 60 + val(substr(t,4,2)) * 7 + asc(right(t,1))
n = mod(n * 37 + 11, 100) + 1
tries = 0
g = 0
do while g <> n
   input "your guess: " to g
   tries = tries + 1
   do case
   case g < n
      ? "more"
   case g > n
      ? "less"
   endcase
   ?
enddo
? "yes, in", tries, iif(tries = 1, "try!", "tries!")
