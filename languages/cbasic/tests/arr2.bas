10 dim a(3,4),b$(2,2),c%(2,3,4),d(2),e$(3)
20 for i=0 to 3:for j=0 to 4:a(i,j)=i*10+j:next:next
30 for i=0 to 3:for j=0 to 4:print a(i,j);:next:print:next
40 for i=0 to 2:for j=0 to 2:b$(i,j)=chr$(65+i)+chr$(48+j):next:next
50 print b$(0,0);b$(2,1);b$(1,2);b$(2,2)
60 for i=0 to 2:for j=0 to 3:for k=0 to 4:c%(i,j,k)=i*100+j*10+k+.7:next:next:next
70 s=0:for i=0 to 2:for j=0 to 3:for k=0 to 4:s=s+c%(i,j,k):next:next:next:print s;c%(2,3,4)
80 u(10,10)=5:u(0,10)=2:print u(10,10)+u(0,10)+u(3,3):v$(3)="auto":print v$(3);v$(4);"."
90 d(a(0,2))=a(1,a(0,3))/4:print d(2);d(0):e$(1)="x":e$(1)=e$(1)+e$(1):print e$(1)
100 t(1)=1/3:t(2)=t(1)*3:print t(1);t(2):a%(3)=7.9:print a%(3);a%(4)
