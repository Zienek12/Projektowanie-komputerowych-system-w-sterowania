clear all; close all;
skala = 60;             %skala czasu (wszystkie czasy w minutach)
schemat = 'KociolBud3CvwCvg_ograniczenia';
IlePom = 3;                     %ile pomieszczen
czas = 3000; czas_skok = 500; czas_koniec = 2500;
%----------------------------------------------------
KociolBud_skryptWN;                             %parametry nominalne
%model (wartosci parametrow z identyfikacji)
T = 1000; T0 = 100; k = 4 / (0.1*QkN);
%===========================================================
%   PI z nasyceniem i antywindup, skok SP, scenariusz II
%===========================================================
Sp = 20;
Tzew0 = TzewN+1;
%moc poczatkowa taka, by Twew0 = Sp (stan ustalony, brak przeregulowania na starcie)
Qk0 = sum(Kcw)*(Sp - Tzew0);                       % = 14625 W
Fg0 = [1, 1, 1] .* FgN;
Qd0 = [0, 0, 0];
KociolBud_skryptP0;
%=================== zaklocenia (brak - tylko skok SP) ===========
dTzew = 0;
dQk = 0;
dFg = [0, 0, 0];
dQd = [0, 0, 0];
%--------- scenariusz II: skok SP poza zakres regulacji ----------
% wymagane Qk = sum(Kcw)*(Sp+dSp-Tzew0) = 375*(23+19) = 15750 W > Qmax = 15000 W
dSp = 3;
%--------- nastawy PI (RB) ---------------------------------------
Kp = 3375;
Ki = Kp/333;
% w modelu: I' = Ki*( e + Ka*(u_sat - u) )  =>  1/Tt = Ki*Ka
% Ka [K/W] = Ti/(Kp*Tt);  Tt = Ti/N  =>  Ka = N/Kp
Ka_N = [1 10 100];                 % N = Ti/Tt (wieksze N = szybsze odwidupowanie)
%--------- 3 przypadki ---------------------------------------------
%    nazwa                  Qmin  Qmax   Ka
przyp = {
    'bez ograniczen',      -inf,  inf,   0;
    'nasycenie',            0,    QkN,   0;
    'antywindup N=1',       0,    QkN,   Ka_N(1)/Kp;
    'antywindup N=10',      0,    QkN,   Ka_N(2)/Kp;
    'antywindup N=100',     0,    QkN,   Ka_N(3)/Kp };
kolor = 'kbrgm';
%--------------------
for i = 1:size(przyp,1)
    Qmin = przyp{i,2}; Qmax = przyp{i,3}; Ka = przyp{i,4};
    tic; tout = sim(schemat, czas); fprintf('%-18s czas obliczen: %.1f s\n', przyp{i,1}, toc);
    t{i}  = tout;
    PV{i} = aTwew_1;
    CV{i} = aCV;         % Qk po nasyceniu
    U{i}  = aU;          % Qk przed nasyceniem
end
%--------------------
figure(1); clf;
subplot(2,1,1); hold on; grid on;
for i = 1:size(przyp,1), plot(t{i}, PV{i}, kolor(i), 'LineWidth', 1.2); end
plot([0 czas_skok czas_skok czas_koniec czas_koniec czas], [Sp Sp Sp+dSp Sp+dSp Sp Sp], 'k:');
xlabel('t [min]'); ylabel('T_{wew} [^oC]'); title('PV - temperatura w pomieszczeniu'); legend([przyp(:,1); {'SP'}], 'Location', 'best');
subplot(2,1,2); hold on; grid on;
for i = 1:size(przyp,1), plot(t{i}, CV{i}, kolor(i), 'LineWidth', 1.2); end
plot([0 czas], [QkN QkN], 'k:');
xlabel('t [min]'); ylabel('Q_k [W]'); title('CV - moc kotla (po nasyceniu)'); legend([przyp(:,1); {'Qmax'}], 'Location', 'best');

figure(2); clf;     % wplyw Ka - sygnal przed nasyceniem (narastanie calki)
hold on; grid on;
for i = 1:size(przyp,1), plot(t{i}, U{i}, kolor(i), 'LineWidth', 1.2); end
plot([0 czas], [QkN QkN], 'k:');
xlabel('t [min]'); ylabel('u = P+I [W]'); title('Sygnal sterujacy przed ogranicznikiem (windup)');
legend([przyp(:,1); {'Qmax'}], 'Location', 'best');
