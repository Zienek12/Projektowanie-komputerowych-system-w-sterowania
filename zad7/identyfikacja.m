clear all; close all;
skala = 60;
schemat = 'KociolBud3CvwCvg_obwody1';
IlePom = 3;
czas = 3000; czas_skok = 500;

KociolBud_skryptWN;

Tzew0 = TzewN+1;
Qk0 = QkN*1;
Fg0 = [1, 1, 1] .* FgN;
Qd0 = [0, 0, 0];
KociolBud_skryptP0;

Az = (TgzN - TzewN) / (TwewN - TzewN);
Bz = (TgzN - TwewN) / (TwewN - TzewN);

Sp = Twew0(1); Sp1 = Twew0(1); Sp2 = Twew0(2); Sp3 = Twew0(3);
dSp = 0; dSp1 = 0; dSp2 = 0; dSp3 = 0;

Kp = 0; Ki = 0;
Kp1 = 0; Ki1 = 0; Kp2 = 0; Ki2 = 0; Kp3 = 0; Ki3 = 0;

dTzew = 0;
dQk = 0;
dFg = [0, 0, 0] .* FgN;
dQd = [0, 0, 0] .* QgN;

if bdIsLoaded(schemat)
    close_system(schemat, 0);
end
load_system(schemat);
set_param([schemat '/To Workspace1'], 'SaveFormat', 'Timeseries');
set_param([schemat '/To Workspace6'], 'SaveFormat', 'Timeseries');

% przelaczniki: 1 = skok wejscia (petla otwarta), 0 = regulator PI
ustaw_przel(schemat, '1', '1');

%% 1) Identyfikacja lokalna: Fg1 -> Twew1, RL wylaczone
dFg = [0.1, 0, 0] .* FgN;
sim(schemat, czas);
[K_L, T_L, T0_L] = m2p(aTwew_1, dFg(1), czas_skok, tau_siec, 1, ...
    'T_{wew1} [^oC]', 'Identyfikacja lokalna: F_g \rightarrow T_{wew}');
[Kp_L, Ki_L] = nastawy_pi(K_L, T_L, T0_L);
dFg = [0, 0, 0] .* FgN;

%% 2) Identyfikacja centralna B: Qk -> Tkz, RL wylaczone
dQk = 0.1 * QkN;
sim(schemat, czas);
[K_CB, T_CB, T0_CB] = m2p(aTkz, dQk, czas_skok, tau_siec, 2, ...
    'T_{kz} [^oC]', 'Identyfikacja centralna B: Q_k \rightarrow T_{kz}, RL off');
[Kp_B, Ki_B] = nastawy_pi(K_CB, T_CB, T0_CB);

%% 3) Identyfikacja centralna A: Qk -> Tkz, RL wlaczone z nastawami z pkt 1
% RL utrzymuja Twew -> moc oddana do pomieszczen stala -> obiekt calkujacy
Kp1 = Kp_L; Ki1 = Ki_L; Kp2 = Kp_L; Ki2 = Ki_L; Kp3 = Kp_L; Ki3 = Ki_L;
ustaw_przel(schemat, '1', '0');
sim(schemat, czas);
[K_CA, T0_CA] = calk(aTkz, dQk, czas_skok, tau_siec, 3, ...
    'T_{kz} [^oC]', 'Identyfikacja centralna A: Q_k \rightarrow T_{kz}, RL on');
C = pidtune(tf(K_CA, [1 0], 'InputDelay', T0_CA), 'PI');
Kp_A = C.Kp; Ki_A = C.Ki;

%% Wyniki
fprintf('\n===== WYNIKI (nastawy PI z pidtune) =====\n');
fprintf('Lokalna  Fg->Twew, K*e^(-T0 s)/(Ts+1): K = %.6g, T = %.4g, T0 = %.4g | Kp_L = %.6g, Ki_L = %.6g\n', K_L,  T_L,  T0_L,  Kp_L, Ki_L);
fprintf('Centr. B Qk->Tkz RL off, K*e^(-T0 s)/(Ts+1): K = %.6g, T = %.4g, T0 = %.4g | Kp_B = %.6g, Ki_B = %.6g\n', K_CB, T_CB, T0_CB, Kp_B, Ki_B);
fprintf('Centr. A Qk->Tkz RL on,  K*e^(-T0 s)/s:      K = %.6g, T0 = %.4g | Kp_A = %.6g, Ki_A = %.6g\n', K_CA, T0_CA, Kp_A, Ki_A);

%% ===================== funkcje lokalne =====================
function ustaw_przel(schemat, rc, rl)
    set_param([schemat '/Manual Switch'], 'CurrentSetting', rc);
    for i = 1:3
        set_param(sprintf('%s/Manual Switch%d', schemat, i), 'CurrentSetting', rl);
    end
end

function [K, T, T0] = m2p(ts, du, czas_skok, tau_siec, nr_fig, ylab, tyt)
    % metoda dwoch punktow (28.3% i 63.2%) -> K*exp(-T0*s)/(T*s+1)
    t = ts.Time(:); y = ts.Data(:,1);
    y0 = y(find(t >= czas_skok, 1));
    dy = y(end) - y0;
    idx28 = find(y >= y0 + 0.283*dy, 1);
    idx63 = find(y >= y0 + 0.632*dy, 1);
    t1 = t(idx28) - czas_skok;
    t2 = t(idx63) - czas_skok;
    T  = 1.5 * (t2 - t1);
    T0 = 1.5 * t1 - 0.5 * t2;
    if T0 < tau_siec   % nierealne opoznienie -> przyjmij opoznienie sieci
        T0 = tau_siec; T = max(t2 - T0, 1);
    end
    K = dy / du;

    t_rel = max(t - czas_skok, 0);
    y_m = y0 + (t_rel >= T0) .* (K*du) .* (1 - exp(-(t_rel - T0) / T));
    figure(nr_fig); hold on; grid on;
    plot(t, y, 'b-', 'LineWidth', 1.5, 'DisplayName', 'Obiekt');
    plot(t, y_m, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Model M2P');
    plot(t(idx28), y(idx28), 'mo', 'MarkerFaceColor', 'm', 'DisplayName', '28.3%');
    plot(t(idx63), y(idx63), 'co', 'MarkerFaceColor', 'c', 'DisplayName', '63.2%');
    xlabel('Czas [min]'); ylabel(ylab); title(tyt);
    legend('Location', 'best');
end

function [K, T0] = calk(ts, du, czas_skok, tau_siec, nr_fig, ylab, tyt)
    % obiekt calkujacy K*exp(-T0*s)/s: asymptota (ostatnie 30% odpowiedzi)
    t = ts.Time(:); y = ts.Data(:,1);
    y0 = y(find(t >= czas_skok, 1));
    i_as = t >= t(end) - 0.3*(t(end) - czas_skok);
    p = polyfit(t(i_as), y(i_as), 1);          % y = a*t + b
    K = p(1) / du;
    T0 = max((y0 - p(2)) / p(1) - czas_skok, tau_siec);

    t_rel = max(t - czas_skok, 0);
    y_m = y0 + K*du * max(t_rel - T0, 0);
    figure(nr_fig); hold on; grid on;
    plot(t, y, 'b-', 'LineWidth', 1.5, 'DisplayName', 'Obiekt');
    plot(t, y_m, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Model K e^{-T_0 s}/s');
    xlabel('Czas [min]'); ylabel(ylab); title(tyt);
    legend('Location', 'best');
end

function [Kp, Ki] = nastawy_pi(K, T, T0)
    C = pidtune(tf(K, [T 1], 'InputDelay', T0), 'PI');
    Kp = C.Kp; Ki = C.Ki;
end
