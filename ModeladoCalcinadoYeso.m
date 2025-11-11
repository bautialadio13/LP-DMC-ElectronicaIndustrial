% ============================
% DMC model builder: 2y-1u-1d (auto-Tfinal + guardas + LTI Simulink)
% ============================

clc;
close all;
clear all;


%% Parámetros base
Ts = 3;              % tiempo de muestreo (s)
ny = 2;              % salidas
nu = 1;              % manipuladas
nd = 2;              % perturbaciones medibles
%nd = 2;
Hp = 200;            % horizonte de predicción (target)
Hc = 10;             % horizonte de control (target)

%% ===== MODELOS IDENTIFICADOS (contínuos) + DELAYS =====
% Ajustá solo estas 6 líneas (ganancias/dinámicas/delays)
L11 = 7;                     % [s] delay U->Y1
L21 = 44;                    % [s] delay U->Y2
Gp11 = tf(4.0, [94 1],  'InputDelay', L11);   % U -> Y1 (ganancia x10 para escala real)
Gp21 = tf(2.5, [368 1], 'InputDelay', L21);  % U -> Y2 (ajustado para rango 0-250)

Ld11 = 30;                   % [s] delay D1->Y1
Ld12 = 40;                   % [s] delay D1->Y2
Ld21 = 50;                   % [s] delay D2->Y1
Ld22 = 60;                   % [s] delay D2->Y2
Gpd11 = tf(-1.0, [64 1],   'InputDelay', Ld11);   % D1 -> Y1
Gpd12 = tf(-0.3, [80 1],   'InputDelay', Ld12);   % D1 -> Y2 (reducido para evitar negativos)
Gpd21 = tf(-0.2, [100 1],  'InputDelay', Ld21);   % D2 -> Y1 (reducido)
Gpd22 = tf(-0.8, [240 1],  'InputDelay', Ld22);   % D2 -> Y2 (reducido)

%% ===== AUTO-Tfinal según tiempos de establecimiento =====
settle_thr = 0.02;                 % banda del 2%
margin_s   = 0;                    % margen extra opcional (s)
Ts_pred    = Hp * Ts;              % al menos cubrir Hp pasos de predicción

models = {Gp11, Gp21, Gpd11, Gpd12, Gpd21, Gpd22};

% Delay máximo declarado (para sumar margen)
getDelay = @(G) (isprop(G,'InputDelay') && ~isempty(G.InputDelay)) * G.InputDelay;
Lmax = 0;
for k = 1:numel(models)
    Lmax = max(Lmax, getDelay(models{k}));
end

% Mayor tiempo de establecimiento (si existe)
tset_list = [];
for k = 1:numel(models)
    try
        info = stepinfo(models{k}, 'SettlingTimeThreshold', settle_thr);
        if isfinite(info.SettlingTime) && ~isnan(info.SettlingTime) && info.SettlingTime > 0
            tset_list(end+1) = info.SettlingTime; 
        end
    catch
        % puede fallar con integradores/atípicos: lo ignoramos acá
    end
end

if isempty(tset_list)
    % Si ningún canal “asienta�? (integradores/rampa), al menos Hp*Ts + Lmax
    Tfinal_raw = Ts_pred + Lmax;
else
    Tset_max   = max(tset_list);
    Tfinal_raw = max(Tset_max + Lmax, Ts_pred + Lmax);
end

Tfinal_raw = Tfinal_raw + margin_s;

% Redondeo hacia arriba al múltiplo de Ts, y asegura mínimo para N>=3
Tfinal = Ts * ceil(max(Tfinal_raw, 3*Ts) / Ts);
N = round(Tfinal / Ts);      % N entero
if N < 3
    warning('hola');
    N = 3;
    Tfinal = N*Ts;
end

%% Respuesta al escalón U -> Y (a{i,j})
%
%a = cell(ny,nu);

%HGp11 = c2d(Gp11, Ts, 'zoh'); [a{1,1}, tku] = step(HGp11, Tfinal); a{1,1} = a{1,1}(2:end);
%HGp21 = c2d(Gp21, Ts, 'zoh'); [a{2,1}, tku] = step(HGp21, Tfinal); a{2,1} = a{2,1}(2:end);

% --- Asegurar que 'a' y 'ad' tienen tama�o correcto y no contienen celdas vac�as
a = cell(ny,nu);
% llenar a con los canales U->Y (ejemplo ya lo ten�as)
HGp11 = c2d(Gp11, Ts, 'zoh'); [tmp, tku] = step(HGp11, Tfinal); a{1,1} = tmp(2:end);
HGp21 = c2d(Gp21, Ts, 'zoh'); [tmp, tku] = step(HGp21, Tfinal); a{2,1} = tmp(2:end);


%% Respuesta al escalón D -> Y (ad{i,j})
%ad = cell(ny,nd);

%HGpd11 = c2d(Gpd11, Ts, 'zoh'); [ad{1,1}, tkd] = step(HGpd11, Tfinal); ad{1,1} = ad{1,1}(2:end);
%HGpd21 = c2d(Gpd21, Ts, 'zoh'); [ad{2,1}, tkd] = step(HGpd21, Tfinal); ad{2,1} = ad{2,1}(2:end);


% Inicializar ad como celda ny x nd y llenarla de forma segura
ad = cell(ny, nd);
% Definir todas las respuestas D->Y (matriz 2x2 completa)
HGpd11 = c2d(Gpd11, Ts, 'zoh'); [tmp, tkd] = step(HGpd11, Tfinal); ad{1,1} = tmp(2:end);
HGpd12 = c2d(Gpd12, Ts, 'zoh'); [tmp, tkd] = step(HGpd12, Tfinal); ad{1,2} = tmp(2:end);
HGpd21 = c2d(Gpd21, Ts, 'zoh'); [tmp, tkd] = step(HGpd21, Tfinal); ad{2,1} = tmp(2:end);
HGpd22 = c2d(Gpd22, Ts, 'zoh'); [tmp, tkd] = step(HGpd22, Tfinal); ad{2,2} = tmp(2:end);

% Para cualquier entrada faltante, rellenar con ceros de longitud Tfinal/Ts
defaultVec = zeros(round(Tfinal/Ts),1); % misma convención que usas
for i = 1:ny
  for j = 1:nd
    if isempty(ad{i,j})
      warning('ad{%d,%d} vacío: rellenando con ceros (suponer sin efecto).', i, j);
      ad{i,j} = defaultVec;
    end
  end
end

%% === Asegurar N entero y longitudes coherentes (a prueba de balas) ===
Na = min(cellfun(@(x) numel(x), a(:)));
Nd = min(cellfun(@(x) numel(x), ad(:)));
N0 = N;
N  = min([N, Na, Nd]);           % usa el mínimo común (por si acaso)
if N ~= N0
    warning('N ajustado a %d por longitud de coeficientes.', N);
end

% Truncar todas las respuestas a longitud N
for i = 1:ny
  for j = 1:nu
    a{i,j}  = a{i,j}(1:N);
  end
  for j = 1:nd
    ad{i,j} = ad{i,j}(1:N);
  end
end

% Vector de tiempo (para plots)
tk = (1:N).' * Ts;   % desde a1/ad1

%% === Guardas de coherencia DMC (Hp/Hc vs N) ===
Hp0 = Hp; Hc0 = Hc;
if Hp > N
    Hp = N;  warning('Hp recortado a %d porque N=%d.', Hp, N);
end
if Hc > Hp
    Hc = Hp; warning('Hc recortado a %d porque Hp=%d.', Hc, Hp);
end

%% MODELADO DIN�?MICO DE U (H, Ar, A, M, Ahp, An1, An2)
% Pendientes finales H (detecta rampas)
H = zeros(ny,nu);
for i = 1:ny
  for j = 1:nu
    H(i,j) = a{i,j}(N) - a{i,j}(N-1);
  end
end

% Matriz Ar (1 si la salida i tiene modo integral/rampa)
Ar = zeros(ny,ny);
for i = 1:ny
  for j = 1:nu
    if abs(H(i,j)) <= 0.005   % tolerancia para "estable"
      H(i,j) = 0.0;
    else
      Ar(i,i) = 1;
    end
  end
end
yrs = sum(abs(H'));            % salidas con rampa
Irs = find(yrs);

% Matriz A (N*ny x nu) con coeficientes a_k por bloques
A = [];
for k = 1:(N-1)
  Aaux = zeros(ny,nu);
  for i = 1:ny
    for j = 1:nu
      Aaux(i,j) = a{i,j}(k);
    end
  end
  A = [A; Aaux];
end
A = [A; H];  % última “fila�? con pendientes (rampas)

% Matriz M (N*ny x N*ny)
Iny = eye(ny);
M = zeros(N*ny, N*ny);
for i = 0:N-3
  M(i*ny+1:i*ny+ny, i*ny+ny+1:i*ny+ny+ny) = Iny;
end
M((N-2)*ny+1:(N-1)*ny, (N-2)*ny+1:(N-1)*ny) = Iny;
M((N-2)*ny+1:(N-1)*ny, (N-1)*ny+1:N*ny)    = Iny;
M((N-1)*ny+1:N*ny,     (N-1)*ny+1:N*ny)    = Ar;

% Matriz dinámica Ahp (ny*Hp x nu*Hc)
Ahp = zeros(ny*Hp, nu*Hc);
for k = 1:Hp
  if k <= Hc, kfin = 1; else, kfin = k - Hc + 1; end
  mu = 0;
  for m = k:kfin
    ibase = (k-1)*ny;
    jbase = (mu)*nu;
    for i = 1:ny
      for j = 1:nu
        Ahp(ibase+i, jbase+j) = a{i,j}(m);
      end
    end
    mu = mu + 1;
  end
end

% Bordes finales An1/An2
An1 = zeros(ny,nu);
An2 = zeros(ny,nu);
for i = 1:ny
  for j = 1:nu
    An1(i,j) = a{i,j}(N-1);
    An2(i,j) = a{i,j}(N-2);
  end
end

%% MODELADO DIN�?MICO DE D (Ad)
Ad = [];
for k = 1:(N-1)
  Adaux = zeros(ny,nd);
  for i = 1:ny
    for j = 1:nd
      Adaux(i,j) = ad{i,j}(k);
    end
  end
  Ad = [Ad; Adaux];
end
Ad = [Ad; zeros(ny,nd)];  % misma convención que tu 7x4

%% ===== LTI discretos listos para Simulink (bloque LTI System) =====
% 2x1 MIMO U->Y y 2x2 MIMO D->Y (a Ts)
G_u2y  = c2d([Gp11; Gp21], Ts, 'zoh');              % 2x1: U -> [Y1; Y2]
G_d2y  = c2d([Gpd11, Gpd12; Gpd21, Gpd22], Ts, 'zoh');  % 2x2: [D1,D2] -> [Y1; Y2]

%% Guardado de las matrices DMC
save modelo_2y1u1d.mat ...
     ny nu nd Ts N Hp Hc ...
     M A Ad Ar Irs ...
     Ahp An1 An2 tk ...
     G_u2y G_d2y

fprintf('Listo: modelo_2y1u1d.mat generado con las matrices DMC.\n');
fprintf('Tfinal= %.0f s, N= %d muestras (Ts= %.3f s, Lmax= %.1f s)\n', Tfinal, N, Ts, Lmax);
if Hp ~= Hp0, fprintf('Aviso: Hp fue ajustado a %d (pedido %d).\n', Hp, Hp0); end
if Hc ~= Hc0, fprintf('Aviso: Hc fue ajustado a %d (pedido %d).\n', Hc, Hc0); end

%% (Opcional) Visual rápido
figure(10); clf
subplot(2,1,1); plot(tk, a{1,1}); grid on; ylabel('U->Y1'); title('Coeficientes U->Y')
subplot(2,1,2); plot(tk, a{2,1}); grid on; ylabel('U->Y2'); xlabel('Tiempo [s]')

figure(11); clf
subplot(2,1,1); plot(tk, ad{1,1}); grid on; ylabel('D->Y1'); title('Coeficientes D->Y')
subplot(2,1,2); plot(tk, ad{2,1}); grid on; ylabel('D->Y2'); xlabel('Tiempo [s]')
