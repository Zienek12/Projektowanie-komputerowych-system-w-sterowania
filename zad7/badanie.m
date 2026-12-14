clear all; close all;
skala = 60;             %skala czasu (wszystkie czasy w minutach) 
%gdy n=60, to Max step size da 0.1 
schemat = 'KociolBud3CvwCvg_obwody1';        
IlePom = 3;                     %ile pomieszczen
czas = 6000; czas_skok = 1000; czas_koniec = 2500;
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

dSp1 = 0;
dSp2 = 0;
dSp3 = 0;
dSp = 0;

Kp = 3808000; Ki = 285900;
Kp1 = 0.0155311; Ki1 = 0.000226564;
Kp2 = 0.0155311; Ki2 = 0.000226564;
Kp3 = 0.0155311; Ki3 = 0.000226564;

[out] = sim(schemat, czas);
aTwew = {aTwew_1, aTwew_2, aTwew_3};

for i = 1:4
    figure(1);
    
    subplot(2,2,i);
    hold on; grid on;
    
    if i ~= 4
        plot(out,aTwew{i});
        title(sprintf('Temperatura w pomieszczeniu %d', i));
        xlabel('Czas[min]');
        ylabel('Temperatura');
    else
        plot(out, aTkz);
    end
end