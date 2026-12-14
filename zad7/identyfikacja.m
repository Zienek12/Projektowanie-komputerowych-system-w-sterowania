clear all; close all;
skala = 60;             %skala czasu (wszystkie czasy w minutach)
schemat = 'KociolBud3CvwCvg_obwody1';
IlePom = 3;             %ile pomieszczen
czas = 3000; czas_skok = 500;
%----------------------------------------------------
KociolBud_skryptWN;     %parametry nominalne
%============= warunki poczatkowe ===================
Tzew0 = TzewN+1;
Qk0 = QkN*1;
Fg0 = [1, 1, 1] .* FgN;
Qd0 = [0, 0, 0];
KociolBud_skryptP0;
dTzew = 0;
dQk = 0;
dFg = [0, 0, 0] .* FgN;
dQd = [0, 0, 0] .* QgN;
%----------------------------------------------------
Az = (TgzN - TzewN) / (TwewN - TzewN);
Bz = (TgzN - TwewN) / (TwewN - TzewN);

Sp = Twew0(1); Sp1 = Twew0(1); Sp2 = Twew0(2); Sp3 = Twew0(3);
dSp = 0; dSp1 = 0; dSp2 = 0; dSp3 = 0;

Kp = 0; Ki = 0;
Kp1 = 0; Ki1 = 0; Kp2 = 0; Ki2 = 0; Kp3 = 0; Ki3 = 0;

load_system(schemat);
% %przelaczniki: '1' = petla otwarta (skok wejscia), '0' = regulator PI
% set_param([schemat '/Manual Switch'],  'CurrentSetting', '1');   %RC wylaczony
% set_param([schemat '/Manual Switch1'], 'CurrentSetting', '1');   %RL1 wylaczony
% set_param([schemat '/Manual Switch2'], 'CurrentSetting', '1');   %RL2 wylaczony
% set_param([schemat '/Manual Switch3'], 'CurrentSetting', '1');   %RL3 wylaczony

%===========================================================
% 1) Identyfikacja lokalna: Fg1 -> Twew1, RL wylaczone (metoda 2 punktow)
%===========================================================
dFg = [0.1, 0, 0] .* FgN;
t = sim(schemat, czas);
[K_L, T_L, T0_L] = m2p(t, aTwew_1(:,1), dFg(1), czas_skok, tau_siec);
C = pidtune(tf(K_L, [T_L 1], 'InputDelay', T0_L), 'PI');
Kp_L = C.Kp; Ki_L = C.Ki;

figure(1); hold on; grid on;
plot(t, aTwew_1(:,1), 'b');
plot(t, aTwew_1(1,1) + (t >= czas_skok+T0_L) .* K_L*dFg(1) .* (1 - exp(-(t-czas_skok-T0_L)/T_L)), 'r--');
title('Identyfikacja lokalna: F_g \rightarrow T_{wew}'); xlabel('Czas[min]'); ylabel('T_{wew1}');
legend('Obiekt', 'Model');
dFg = [0, 0, 0] .* FgN;

dQk = 0.1 * QkN;
t = sim(schemat, czas);
[K_B, T_B, T0_B] = m2p(t, aTkz(:,1), dQk, czas_skok, tau_siec);
C = pidtune(tf(K_B, [T_B 1], 'InputDelay', T0_B), 'PI');
Kp_B = C.Kp; Ki_B = C.Ki;

figure(2); hold on; grid on;
plot(t, aTkz(:,1), 'b');
plot(t, aTkz(1,1) + (t >= czas_skok+T0_B) .* K_B*dQk .* (1 - exp(-(t-czas_skok-T0_B)/T_B)), 'r--');
title('Identyfikacja centralna B: Q_k \rightarrow T_{kz}, RL wyl.'); xlabel('Czas[min]'); ylabel('T_{kz}');
legend('Obiekt', 'Model');

Kp1 = Kp_L; Ki1 = Ki_L; Kp2 = Kp_L; Ki2 = Ki_L; Kp3 = Kp_L; Ki3 = Ki_L;
% set_param([schemat '/Manual Switch1'], 'CurrentSetting', '1');   %RL1 wlaczony
% set_param([schemat '/Manual Switch2'], 'CurrentSetting', '1');   %RL2 wlaczony
% set_param([schemat '/Manual Switch3'], 'CurrentSetting', '0');   %RL3 wlaczony
t = sim(schemat, czas);
y = aTkz(:,1);
i1 = find(t >= czas - 500, 1);                   
nachyl = (y(end) - y(i1)) / (t(end) - t(i1));    
K_A = nachyl / dQk;
T0_A = tau_siec;
Kp_A = 0.9 / (K_A * T0_A);      
Ki_A = Kp_A / (3.33 * T0_A);     

figure(3); hold on; grid on;
plot(t, y, 'b');
plot(t, y(end) + nachyl*(t - t(end)), 'r--');
title('Identyfikacja centralna A: Q_k \rightarrow T_{kz}, RL wl.'); xlabel('Czas[min]'); ylabel('T_{kz}');
legend('Obiekt', 'Asymptota');

dQk = 0;
% set_param([schemat '/Manual Switch1'], 'CurrentSetting', '1');
% set_param([schemat '/Manual Switch2'], 'CurrentSetting', '1');
% set_param([schemat '/Manual Switch3'], 'CurrentSetting', '1');

%===========================================================
% WYNIKI
%===========================================================
fprintf('\n===== WYNIKI (RL i RC-B: pidtune, RC-A: Ziegler-Nichols) =====\n');
fprintf('RL (oba scen.) Fg->Twew  K*e^(-T0s)/(Ts+1): K = %.4g, T = %.4g, T0 = %.4g | Kp = %.4g, Ki = %.4g\n', K_L, T_L, T0_L, Kp_L, Ki_L);
fprintf('RC scen. B     Qk->Tkz   K*e^(-T0s)/(Ts+1): K = %.4g, T = %.4g, T0 = %.4g | Kp = %.4g, Ki = %.4g\n', K_B, T_B, T0_B, Kp_B, Ki_B);
fprintf('RC scen. A     Qk->Tkz   K*e^(-T0s)/s:      K = %.4g, T0 = %.4g             | Kp = %.4g, Ki = %.4g\n', K_A, T0_A, Kp_A, Ki_A);

%===========================================================
function [K, T, T0] = m2p(t, y, du, czas_skok, tau_siec)
    y0 = y(1); dy = y(end) - y0;
    t1 = t(find(y >= y0 + 0.283*dy, 1)) - czas_skok;
    t2 = t(find(y >= y0 + 0.632*dy, 1)) - czas_skok;
    T  = 1.5 * (t2 - t1);
    T0 = 1.5 * t1 - 0.5 * t2;
    if T0 < tau_siec            
        T0 = tau_siec; T = t2 - T0;
    end
    K = dy / du;
end
