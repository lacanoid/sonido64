* friends: an address book
use friends
do while .t.
   clear
   @ 1,2 say "FRIENDS: " + str(reccount(),3)
   @ 3,2 say "L  list them"
   @ 4,2 say "F  find one"
   @ 5,2 say "A  add one"
   @ 6,2 say "B  birthdays, by month"
   @ 7,2 say "Q  save and end"
   @ 9,2 say "? "
   wait "" to key
   do case
   case upper(key) = "L"
      list off name, city, phone
      wait
   case upper(key) = "F"
      do find
   case upper(key) = "A"
      append
   case upper(key) = "B"
      do months
   case upper(key) = "Q"
      close
      return
   endcase
enddo

procedure find
accept "a part of the name: " to part
part = upper(trim(part))
locate for part $ upper(name)
do while found()
   ? trim(name) + ", " + trim(city) + ", " + phone
   ?? "  born", born
   continue
enddo
?
wait
return

procedure months
m = 1
do while m <= 12
   list off born, name for month(born) = m
   m = m + 1
enddo
wait
return
