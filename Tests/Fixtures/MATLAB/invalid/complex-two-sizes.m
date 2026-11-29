% expect: complex takes two arrays of one size, not 1x2 and 1x3
% octave: complex: dimension mismatch
z = complex([1 2], [1 2 3]);
