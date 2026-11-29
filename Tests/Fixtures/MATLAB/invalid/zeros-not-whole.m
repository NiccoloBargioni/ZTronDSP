% expect: zeros takes whole numbers of rows and columns, not 1.5
% octave: conversion of 1.5 to int64_t value failed
E = zeros(1.5, 2);
