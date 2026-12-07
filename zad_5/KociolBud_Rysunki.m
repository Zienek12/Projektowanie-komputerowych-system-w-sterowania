% Generuje rysunki do sprawozdania: RB i RP, histereza 14 i mniejsza, czas 100 min
clear all; close all;
skala = 60; schemat = 'KociolBud3CvwCvg'; IlePom = 3;
czas = 100; czas_skok = 20;
KociolBud_skryptWN;
T = 1000; T0 = 100; k = 4 / (0.1*QkN);
Tzew0 = TzewN+1;
Qk_max = 1.2*QkN; Qk0 = QkN; Fg0 = [1,1,1].*FgN; Qd0 = [0,0,0];
KociolBud_skryptP0;
Twew_zad = TwewN;
dTzew = 0; dTwew = 1; dQk = 0; dFg = [0,0,0].*FgN; dQd = [0,0,0].*QgN;
Az = (TgzN - TzewN) / (TwewN - TzewN);
Bz = (TgzN - TwewN) / (TwewN - TzewN);
if ~exist('rys','dir'), mkdir rys; end
load_system(schemat);
hh = [14 3]; nazwa = {'RB','RP'}; sw = {'1','0'};
for ih = 1:numel(hh)
  h_rel = hh(ih);
  f = figure('Visible','off','Position',[100 100 900 700]);
  for r = 1:2
    set_param([schemat '/Wybor Rb i Rp'],'sw',sw{r});
    [t] = sim(schemat, czas);
    subplot(3,2,r);   plot(t,aTwew_1,'LineWidth',1.2); grid on; title([nazwa{r} ': T_{wew}']); ylabel('[^\circC]');
    subplot(3,2,2+r); stairs(t,aQk,'LineWidth',1.2); grid on; title([nazwa{r} ': CV (Q_k)']); ylabel('[W]');
    subplot(3,2,4+r); plot(t,aTkz,'LineWidth',1.2); grid on; title([nazwa{r} ': T_{kz}']); ylabel('[^\circC]'); xlabel('Czas [min]');
  end
  sgtitle(sprintf('h = %g', h_rel));
  exportgraphics(f, sprintf('rys/h%g.pdf', h_rel));
  exportgraphics(f, sprintf('rys/h%g.png', h_rel), 'Resolution', 150);
end
