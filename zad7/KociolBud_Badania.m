clear all; close all;
skala = 60;             %skala czasu (wszystkie czasy w minutach) 
%gdy n=60, to Max step size daæ 0.1 
schemat = 'KociolBud3CvwCvg_obwody';        
IlePom = 3;                     %ile pomieszczen
czas = 3000; czas_skok = 500; czas_koniec = 2500;
%----------------------------------------------------
kolor = 'rgbcm'; linia = ['- '; '--'; ': '];
KociolBud_skryptWN;                             %obliczenia parametrow (warunki nominalne), nazwa schematu
%model (wartosci parametrow z identyfikacji)
T = 1000; T0 = 100; k = 4 / (0.1*QkN);      %4 / 3000 = 0.0013
%===========================================================
%            BADANIA 
%===========================================================
%============= warunki poczatkowe nominalne  ===================
Tzew0 = TzewN+1;                  
Qk0 = QkN*1;
Fg0 = [1, 1, 1] .* FgN;
Qd0 = [0, 0, 0];                                   
KociolBud_skryptP0;
dTzew = 1;
dQk = 0*QkN;
dFg = [0, 0, 0] .* FgN;    
dQd = [0, 0, 0] .* QgN;    
%-------------------------------------------------------
Az = (TgzN - TzewN) / (TwewN - TzewN);
Bz = (TgzN - TwewN) / (TwewN - TzewN);

Sp1 = 20;
Sp2 = 21;
Sp3 = 19;
Sp = 20;

dSp1 = 1;
dSp2 = -1;
dSp3 = 1;
dSp = 1;

Kp = 0; Ki = 0;
Kp1 = 0; Ki1 = 0;
Kp2 = 0; Ki2 = 0;
Kp3 = 0; Ki3 = 0;




load_system(schemat);


for i = 1:4
    [out] = sim(schemat, czas);
    figure(1);
end