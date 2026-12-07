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

Sp = Twew0(1);
Sp1 = Twew0(1);
Sp2 = Twew0(2);
Sp3 = Twew0(3);
dSp = 0; dSp1 = 0; dSp2 = 0; dSp3 = 0;

Kp = 0; Ki = 0;
Kp1 = 0; Ki1 = 0;
Kp2 = 0; Ki2 = 0;
Kp3 = 0; Ki3 = 0;

dTzew = 0;
dQk = 0;
dFg = [0, 0, 0] .* FgN;
dQd = [0, 0, 0] .* QgN;

if bdIsLoaded(schemat)
    close_system(schemat, 0);
end
load_system(schemat);

% przelaczniki: 1 = skok wejscia (petla otwarta), 0 = regulator PI
set_param([schemat '/Manual Switch'],  'CurrentSetting', '1');
set_param([schemat '/Manual Switch1'], 'CurrentSetting', '1');
set_param([schemat '/Manual Switch2'], 'CurrentSetting', '1');
set_param([schemat '/Manual Switch3'], 'CurrentSetting', '1');

% Zapis sygnalow jako timeseries -> kazdy sygnal ma wlasny wektor czasu
set_param([schemat '/To Workspace1'], 'SaveFormat', 'Timeseries');
set_param([schemat '/To Workspace6'], 'SaveFormat', 'Timeseries');

dFg = [0.1, 0, 0] .* FgN;
sim(schemat, czas);
t = aTwew_1.Time(:); y = aTwew_1.Data(:,1); du = dFg(1);

idx_skok = find(t >= czas_skok, 1);
y0 = y(idx_skok);
y_inf = y(end);
dy = y_inf - y0;
y28 = y0 + 0.283 * dy;
y63 = y0 + 0.632 * dy;
idx28 = find(y >= y28, 1);
idx63 = find(y >= y63, 1);
t1 = t(idx28) - czas_skok;
t2 = t(idx63) - czas_skok;

T_L  = 1.5 * (t2 - t1);
T0_L = 1.5 * t1 - 0.5 * t2;
if T0_L < tau_siec   % M2P daje nierealne opoznienie -> przyjmij opoznienie sieci
    T0_L = tau_siec; T_L = max(t2 - T0_L, 1);
end
K_L  = dy / du;

t_rel = max(t - czas_skok, 0);
y_m = y0 + (t_rel >= T0_L) .* (K_L * du) .* (1 - exp(-(t_rel - T0_L) / T_L));

figure(1); hold on; grid on;
plot(t, y, 'b-', 'LineWidth', 1.5, 'DisplayName', 'Obiekt Fg\to Twew');
plot(t, y_m, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Model M2P');
plot(t(idx28), y(idx28), 'mo', 'MarkerFaceColor', 'm', 'DisplayName', '28.3%');
plot(t(idx63), y(idx63), 'co', 'MarkerFaceColor', 'c', 'DisplayName', '63.2%');
xlabel('Czas [min]'); ylabel('T_{wew1} [^oC]');
title('Identyfikacja lokalna M2P: F_g \rightarrow T_{wew}');
legend('Location', 'best');

KpL_ZN = 0.9 * T_L / (K_L * T0_L);
TiL_ZN = 3.33 * T0_L;
KiL_ZN = KpL_ZN / TiL_ZN;

G_L = tf(K_L, [T_L 1], 'InputDelay', max(T0_L, eps));
C_L = pidtune(G_L, 'PI');
KpL_PT = C_L.Kp; KiL_PT = C_L.Ki; TiL_PT = KpL_PT / KiL_PT;

% fprintf('\n===== IDENTYFIKACJA LOKALNA (Fg -> Twew) =====\n');
% fprintf('K = %.6g, T = %.5g, T0 = %.5g\n', K_L, T_L, T0_L);
% fprintf('t1 = %.2f, t2 = %.2f, dy = %.4f, dFg = %.6g\n', t1, t2, dy, du);
% fprintf('ZN:      Kp = %.6g, Ti = %.6g, Ki = %.6g\n', KpL_ZN, TiL_ZN, KiL_ZN);
% fprintf('pidtune: Kp = %.6g, Ti = %.6g, Ki = %.6g\n', KpL_PT, TiL_PT, KiL_PT);

dFg = [0, 0, 0] .* FgN;
dQk = 0.1 * QkN;

sim(schemat, czas);
t = aTkz.Time(:); y = aTkz.Data(:,1); du = dQk;

idx_skok = find(t >= czas_skok, 1);
y0 = y(idx_skok);
y_inf = y(end);
dy = y_inf - y0;
y28 = y0 + 0.283 * dy;
y63 = y0 + 0.632 * dy;
idx28 = find(y >= y28, 1);
idx63 = find(y >= y63, 1);
t1 = t(idx28) - czas_skok;
t2 = t(idx63) - czas_skok;

T_CB  = 1.5 * (t2 - t1);
T0_CB = 1.5 * t1 - 0.5 * t2;
if T0_CB < tau_siec   % M2P daje nierealne opoznienie -> przyjmij opoznienie sieci
    T0_CB = tau_siec; T_CB = max(t2 - T0_CB, 1);
end
K_CB  = dy / du;

t_rel = max(t - czas_skok, 0);
y_m = y0 + (t_rel >= T0_CB) .* (K_CB * du) .* (1 - exp(-(t_rel - T0_CB) / T_CB));

figure(2); hold on; grid on;
plot(t, y, 'b-', 'LineWidth', 1.5, 'DisplayName', 'Obiekt Qk\to Tkz (RL off)');
plot(t, y_m, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Model M2P');
plot(t(idx28), y(idx28), 'mo', 'MarkerFaceColor', 'm', 'DisplayName', '28.3%');
plot(t(idx63), y(idx63), 'co', 'MarkerFaceColor', 'c', 'DisplayName', '63.2%');
xlabel('Czas [min]'); ylabel('T_{kz} [^oC]');
title('Identyfikacja centralna M2P (B): Q_k \rightarrow T_{kz}, RL off');
legend('Location', 'best');

KpCB_ZN = 0.9 * T_CB / (K_CB * T0_CB);
TiCB_ZN = 3.33 * T0_CB;
KiCB_ZN = KpCB_ZN / TiCB_ZN;

G_CB = tf(K_CB, [T_CB 1], 'InputDelay', max(T0_CB, eps));
C_CB = pidtune(G_CB, 'PI');
KpCB_PT = C_CB.Kp; KiCB_PT = C_CB.Ki; TiCB_PT = KpCB_PT / KiCB_PT;

% fprintf('\n===== IDENTYFIKACJA CENTRALNA B (Qk -> Tkz, RL off) =====\n');
% fprintf('K = %.6g, T = %.5g, T0 = %.5g\n', K_CB, T_CB, T0_CB);
% fprintf('t1 = %.2f, t2 = %.2f, dy = %.4f, dQk = %.6g\n', t1, t2, dy, du);
% fprintf('ZN:      Kp = %.6g, Ti = %.6g, Ki = %.6g\n', KpCB_ZN, TiCB_ZN, KiCB_ZN);
% fprintf('pidtune: Kp = %.6g, Ti = %.6g, Ki = %.6g\n', KpCB_PT, TiCB_PT, KiCB_PT);

Kp1 = KpL_PT; Ki1 = KiL_PT;
Kp2 = KpL_PT; Ki2 = KiL_PT;
Kp3 = KpL_PT; Ki3 = KiL_PT;
Kp = 0; Ki = 0;
dQk = 0.1 * QkN;
dFg = [0, 0, 0] .* FgN;

set_param([schemat '/Manual Switch'],  'CurrentSetting', '1');   % RC wylaczona
set_param([schemat '/Manual Switch1'], 'CurrentSetting', '0');   % RL wlaczone
set_param([schemat '/Manual Switch2'], 'CurrentSetting', '0');
set_param([schemat '/Manual Switch3'], 'CurrentSetting', '0');

sim(schemat, czas);
t = aTkz.Time(:); y = aTkz.Data(:,1); du = dQk;

idx_skok = find(t >= czas_skok, 1);
y0 = y(idx_skok);
y_inf = y(end);
dy = y_inf - y0;
y28 = y0 + 0.283 * dy;
y63 = y0 + 0.632 * dy;
idx28 = find(y >= y28, 1);
idx63 = find(y >= y63, 1);
t1 = t(idx28) - czas_skok;
t2 = t(idx63) - czas_skok;

T_CA  = 1.5 * (t2 - t1);
T0_CA = 1.5 * t1 - 0.5 * t2;
if T0_CA < tau_siec   % M2P daje nierealne opoznienie -> przyjmij opoznienie sieci
    T0_CA = tau_siec; T_CA = max(t2 - T0_CA, 1);
end
K_CA  = dy / du;

t_rel = max(t - czas_skok, 0);
y_m = y0 + (t_rel >= T0_CA) .* (K_CA * du) .* (1 - exp(-(t_rel - T0_CA) / T_CA));

figure(3); hold on; grid on;
plot(t, y, 'b-', 'LineWidth', 1.5, 'DisplayName', 'Obiekt Qk\to Tkz (RL on)');
plot(t, y_m, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Model M2P');
plot(t(idx28), y(idx28), 'mo', 'MarkerFaceColor', 'm', 'DisplayName', '28.3%');
plot(t(idx63), y(idx63), 'co', 'MarkerFaceColor', 'c', 'DisplayName', '63.2%');
xlabel('Czas [min]'); ylabel('T_{kz} [^oC]');
title('Identyfikacja centralna M2P (A): Q_k \rightarrow T_{kz}, RL on');
legend('Location', 'best');

KpCA_ZN = 0.9 * T_CA / (K_CA * T0_CA);
TiCA_ZN = 3.33 * T0_CA;
KiCA_ZN = KpCA_ZN / TiCA_ZN;

G_CA = tf(K_CA, [T_CA 1], 'InputDelay', max(T0_CA, eps));
C_CA = pidtune(G_CA, 'PI');
KpCA_PT = C_CA.Kp; KiCA_PT = C_CA.Ki; TiCA_PT = KpCA_PT / KiCA_PT;

% fprintf('\n===== IDENTYFIKACJA n');
% fprintf('K = %.6g, T = %.5g, T0 = %.5g\n', K_CA, T_CA, T0_CA);
% fprintf('t1 = %.2f, t2 = %.2f, dy = %.4f, dQk = %.6g\n', t1, t2, dy, du);
% fprintf('ZN:      Kp = %.6g, Ti = %.6g, Ki = %.6g\n', KpCA_ZN, TiCA_ZN, KiCA_ZN);
% fprintf('pidtune: Kp = %.6g, Ti = %.6g, Ki = %.6g\n', KpCA_PT, TiCA_PT, KiCA_PT);

fprintf('\n=====  =====\n');
fprintf('K_L = %.7g; T_L = %.5g; T0_L = %.5g;\n', K_L, T_L, T0_L);
fprintf('Kp1 = %.6g; Ki1 = %.6g; Kp2 = Kp1; Ki2 = Ki1; Kp3 = Kp1; Ki3 = Ki1;\n', KpL_PT, KiL_PT);
fprintf('K_CB = %.7g; T_CB = %.5g; T0_CB = %.5g;\n', K_CB, T_CB, T0_CB);
fprintf('Kp_B = %.6g; Ki_B = %.6g;\n', KpCB_ZN, KiCB_ZN);
fprintf('K_CA = %.7g; T_CA = %.5g; T0_CA = %.5g;\n', K_CA, T_CA, T0_CA);
fprintf('Kp_A = %.6g; Ki_A = %.6g;\n', KpCA_ZN, KiCA_ZN);
fprintf('========================\n');
