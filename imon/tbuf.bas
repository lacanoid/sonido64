10 rem tbuf: clears the tape buffer, where the shells' launcher is, then ends
20 rem (a test for xdos64: with the nucleus at $cf00 the shell still comes back)
30 for i=820 to 1019:poke i,0:next
40 print "tape buffer cleared"
