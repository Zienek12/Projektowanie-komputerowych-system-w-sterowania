clear all; close all;
skala = 60;             %skala czasu (wszystkie czasy w minutach) 
%gdy n=60, to Max step size dac 0.1 
schemat = 'KociolBud3CvwCvg';        
IlePom = 3;                     %ile pomieszczen
czas = 6000; czas_skok = 500; czas_powrot = 2500;
%----------------------------------------------------
KociolBud_skryptWN;                             %obliczenia parametrow (warunki nominalne), nazwa schematu
%model (wartosci parametrow z identyfikacji)
T = 1000; T0 = 100; k = 4 / (0.1*QkN);      %4 / 3000 = 0.0013
%===========================================================
%   BADANIA: wlasny regulator PI z nasyceniem i anti-windup
%   Regulacja bezposrednia (RB): PV = Tkz, CV = Qk
%   Skok SP, scenariusz II - UR chwilowo wychodzi poza zakres regulacji
%
%   Regulator (podsystem 'Regulator PI' w schemacie):
%     e  = SP - PV
%     u1 = Kp*e + ui,   dui/dt = Ki*( e - Ka*(u1 - u) )     (back-calculation)
%     u  = sat(u1, Qmin, Qmax)                              (CV = Qk)
%===========================================================
%============= warunki poczatkowe ===================
Tzew0 = TzewN+1;                  
Qk0 = 0.8*QkN;                      %12 kW - punkt pracy z zapasem mocy
Fg0 = [1, 1, 1] .* FgN;
Qd0 = [0, 0, 0];                                   %zawsze
KociolBud_skryptP0;                                %m.in. Tkz0
G0 = -A^-1*B; Kst = G0(7,2);        %wzmocnienie statyczne Qk -> Tkz [K/W]
%=================== zaklocenia - brak, tylko skok SP ======================
dTzew = 0;
dQk = 0;
dFg = [0, 0, 0] .* FgN;
dQd = [0, 0, 0] .* QgN;
%=================== wartosc zadana (scenariusz II) ======================
Sp0 = Tkz0;                 %start w stanie ustalonym (CV = Qk0 w zakresie)
dSp = 30;                   %w czasie [czas_skok, czas_powrot] SP = Sp0 + dSp
Qwym = Qk0 + dSp/Kst;       %moc potrzebna do osiagniecia Sp0+dSp
fprintf('Tkz0 = %.2f, Qk0 = %.0f W, wymagane Qk przy SP+dSp = %.0f W > Qmax = %.0f W\n', Tkz0, Qk0, Qwym, QkN);
%=================== nastawy PI (RB, Ziegler-Nichols z zad. 4) =============
Kp = 189.5981; Ti = 523.9755; Ki = Kp/Ti;
%=================== przypadki ======================
% Ka = N/Kp  <=>  stala czasowa odwijania Tt = Ti/N
%    nazwa                    Qmin   Qmax   Ka
przyp = {
    '1) bez ograniczen',      -inf,  inf,   0;
    '2) nasycenie',            0,    QkN,   0;
    '3) antywindup Ka=10/Kp',  0,    QkN,   10/Kp };
Ka_vect = [0, 0.1, 1, 10, 100]/Kp;         %badanie wplywu Ka
%-------------------------------------------------------
load_system(schemat);
wyn = struct([]);
lista = [przyp; [cellfun(@(x) sprintf('Ka = %g/Kp', x*Kp), num2cell(Ka_vect), 'UniformOutput', false)', ...
                 num2cell(zeros(numel(Ka_vect),1)), num2cell(QkN*ones(numel(Ka_vect),1)), num2cell(Ka_vect')]];
for i = 1:size(lista,1)
    Qmin = lista{i,2}; Qmax = lista{i,3}; Ka = lista{i,4};
    [t] = sim(schemat, czas);
    wyn(i).nazwa = lista{i,1}; wyn(i).t = t;
    wyn(i).PV = aTkz; wyn(i).CV = aQk; wyn(i).U1 = aU1; wyn(i).SP = aSP;
    %wskazniki
    e = aSP - aTkz;
    wyn(i).IAE = trapz(t, abs(e));
    wyn(i).U1max = max(aU1);
    k_pow = find(t > czas_powrot & abs(e) > 0.02*dSp, 1, 'last');   %pasmo 2% dSp
    wyn(i).t_reg = t(k_pow) - czas_powrot;                          %czas regulacji po powrocie SP
    wyn(i).PVmin = min(aTkz(t > czas_powrot));
end
%------------- tabela wskaznikow -------------
fprintf('\n%-24s %10s %12s %14s %12s\n', 'przypadek', 'max u1[W]', 'min PV[C]', 't_reg po SP-[min]', 'IAE');
for i = 1:numel(wyn)
    fprintf('%-24s %10.0f %12.2f %14.0f %12.0f\n', wyn(i).nazwa, wyn(i).U1max, wyn(i).PVmin, wyn(i).t_reg, wyn(i).IAE);
end
%===================== RYSUNKI =====================
if ~exist('rys', 'dir'), mkdir('rys'); end
kol3 = {[0 0 0], [0.85 0.1 0.1], [0 0.45 0.9]};
%--- rys. 1: porownanie 3 przypadkow ---
figure(1); set(gcf, 'Position', [100 100 900 700]);
subplot(2,1,1); hold on; grid on; box on;
plot(wyn(1).t, wyn(1).SP, 'Color', [0.5 0.5 0.5], 'LineStyle', ':', 'LineWidth', 1.5);
for i = 1:3, plot(wyn(i).t, wyn(i).PV, 'Color', kol3{i}, 'LineWidth', 1.3); end
title('PV - temperatura wody zasilajacej T_{kz}'); xlabel('t [min]'); ylabel('T_{kz} [^oC]');
legend(['SP'; przyp(:,1)], 'Location', 'northeast');
subplot(2,1,2); hold on; grid on; box on;
for i = 1:3, plot(wyn(i).t, wyn(i).CV, 'Color', kol3{i}, 'LineWidth', 1.3); end
for i = 2:3, plot(wyn(i).t, wyn(i).U1, 'Color', kol3{i}, 'LineStyle', '--', 'LineWidth', 1); end
yline(QkN, 'k:', 'Q_{max}', 'LineWidth', 1.2);
title('CV - moc kotla Q_k (linia ciagla: po nasyceniu u, przerywana: przed nasyceniem u_1)');
xlabel('t [min]'); ylabel('Q_k [W]');
legend([przyp(:,1); {'2) u_1'; '3) u_1'}], 'Location', 'northeast');
exportgraphics(gcf, fullfile('rys', 'porownanie_3_przypadkow.png'), 'Resolution', 150);
%--- rys. 2: wplyw Ka ---
idx = 4:numel(wyn); kolKa = parula(numel(idx)+1);
figure(2); set(gcf, 'Position', [150 80 900 850]);
subplot(3,1,1); hold on; grid on; box on;
plot(wyn(1).t, wyn(1).SP, 'Color', [0.5 0.5 0.5], 'LineStyle', ':', 'LineWidth', 1.5);
for j = 1:numel(idx), plot(wyn(idx(j)).t, wyn(idx(j)).PV, 'Color', kolKa(j,:), 'LineWidth', 1.3); end
title('Wplyw K_a - PV (T_{kz})'); xlabel('t [min]'); ylabel('T_{kz} [^oC]');
legend(['SP', {wyn(idx).nazwa}], 'Location', 'northeast');
subplot(3,1,2); hold on; grid on; box on;
for j = 1:numel(idx), plot(wyn(idx(j)).t, wyn(idx(j)).CV, 'Color', kolKa(j,:), 'LineWidth', 1.3); end
yline(QkN, 'k:', 'Q_{max}');
title('Wplyw K_a - CV (Q_k po nasyceniu)'); xlabel('t [min]'); ylabel('Q_k [W]');
subplot(3,1,3); hold on; grid on; box on;
for j = 1:numel(idx), plot(wyn(idx(j)).t, wyn(idx(j)).U1, 'Color', kolKa(j,:), 'LineWidth', 1.3); end
yline(QkN, 'k:', 'Q_{max}');
title('Wplyw K_a - wyjscie regulatora przed nasyceniem u_1 (windup)'); xlabel('t [min]'); ylabel('u_1 [W]');
exportgraphics(gcf, fullfile('rys', 'wplyw_Ka.png'), 'Resolution', 150);
