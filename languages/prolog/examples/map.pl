% MAP: colour the countries around
% Slovenia: no two neighbours alike.
% RUN shows one way; then ask
%   map(I, A, S, H, C, B).
colour(red). colour(green).
colour(blue). colour(yellow).
% next(X, Y): two different colours
next(X, Y) :- colour(X), colour(Y), X \= Y.
% I italy A austria S slovenia
% H hungary C croatia B bosnia
map(I, A, S, H, C, B) :-
  next(I, A), next(I, S), next(A, S),
  next(A, H), next(S, H), next(S, C),
  next(H, C), next(C, B).
main :- map(I, A, S, H, C, B),
  show(italy, I), show(austria, A),
  show(slovenia, S), show(hungary, H),
  show(croatia, C), show(bosnia, B).
show(Land, Colour) :-
  write(Land), write(': '), write(Colour), nl.
