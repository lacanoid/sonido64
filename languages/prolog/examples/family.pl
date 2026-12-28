% FAMILY: who is who. Try:
%   parent(X, maja).
%   grandparent(ana, Who).
%   sister(S, tine).
%   ancestor(A, zoja).
parent(ana, eva).
parent(ana, tine).
parent(jan, eva).
parent(jan, tine).
parent(eva, maja).
parent(eva, luka).
parent(tine, nika).
parent(maja, zoja).
woman(ana). woman(eva).
woman(maja). woman(nika).
woman(zoja).
man(jan). man(tine). man(luka).
mother(M, C) :- parent(M, C), woman(M).
father(F, C) :- parent(F, C), man(F).
grandparent(G, C) :- parent(G, P), parent(P, C).
sibling(A, B) :- mother(M, A), mother(M, B), A \= B.
sister(S, B) :- sibling(S, B), woman(S).
aunt(A, C) :- parent(P, C), sister(A, P).
ancestor(A, C) :- parent(A, C).
ancestor(A, C) :- parent(A, P), ancestor(P, C).
main :- write('the grandchildren of ana:'), nl, all.
all :- grandparent(ana, C), write('  '), write(C), nl, fail.
all.
