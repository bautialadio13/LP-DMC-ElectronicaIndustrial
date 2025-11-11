% ============================================================================
% SCRIPT PARA CONSTRUIR EL MODELO SIMULINK AUTOMÁTICAMENTE
% Sistema DMC-LP para Calcinadora de Yeso (2y-1u-2d)
% ============================================================================

clc; clear; close all;

% =========================================================================
% PASO 1: GENERAR EL ARCHIVO DEL MODELO DMC
% =========================================================================
fprintf('Generando modelo DMC (modelo_2y1u1d.mat)...\n');
run('ModeladoCalcinadoYeso.m');
fprintf('Modelo DMC generado exitosamente.\n\n');

% Cargar el modelo generado al workspace
load('modelo_2y1u1d.mat');

% Nombre del modelo Simulink (diferente para evitar conflicto)
model_name = 'SimulinkDMC_Yeso';

% Cerrar el modelo si está abierto
if bdIsLoaded(model_name)
    close_system(model_name, 0);
end

% Crear nuevo modelo
new_system(model_name);
open_system(model_name);

% Configurar parámetros del solver
set_param(model_name, 'SolverType', 'Fixed-step');
set_param(model_name, 'Solver', 'FixedStepDiscrete');
set_param(model_name, 'FixedStep', '3');  % Ts = 3 segundos
set_param(model_name, 'StopTime', '3000');
set_param(model_name, 'SaveOutput', 'on');
set_param(model_name, 'SaveFormat', 'Dataset');

%% ========================================================================
%  PARÁMETROS Y POSICIONES DE BLOQUES
% =========================================================================

% Archivo del modelo DMC
file_model = '''modelo_2y1u1d.mat''';

% Parámetros DMC Controller
weights_y = '[1; 1]';
weights_u = '[0.1]';
eqce_Du = '[1e-6]';
ramp_sp = '[360]';
ramprate = '[0.1]';
limits_y = '[400; 100; 200; 50]';  % [Y1_high; Y2_high; Y1_low; Y2_low]

% Parámetros LP Module
benCV_lp = '[100; 0]';
costMV_lp = '[1]';
limit_u = '[100; 0]';  % [U_high; U_low]
limit_Du = '[5]';

% Parámetros Predictor
dato_rf = '[0.5; 0.5]';

%% ========================================================================
%  CREACIÓN DE BLOQUES - SECCIÓN SUPERIOR (PREDICTOR Y CONTROL)
% =========================================================================

% --- Entrada y(k) ---
add_block('simulink/Sources/In1', [model_name '/y(k)']);
set_param([model_name '/y(k)'], 'Position', [50, 250, 80, 270]);

% --- Delay para y(k) ---
add_block('simulink/Discrete/Unit Delay', [model_name '/delay']);
set_param([model_name '/delay'], 'Position', [130, 175, 170, 215]);
set_param([model_name '/delay'], 'SampleTime', '3');

% --- Mux para entrada al PREDICTOR (necesario conectar antes de crear PREDICTOR) ---
add_block('simulink/Signal Routing/Mux', [model_name '/Mux_Pred']);
set_param([model_name '/Mux_Pred'], 'Position', [180, 210, 185, 280]);
set_param([model_name '/Mux_Pred'], 'Inputs', '3');

% --- Bloque PREDICTOR (S-Function) ---
predictor_pos = [230, 155, 310, 335];
add_block('simulink/User-Defined Functions/S-Function', [model_name '/PREDICTOR']);
set_param([model_name '/PREDICTOR'], 'Position', predictor_pos);
set_param([model_name '/PREDICTOR'], 'FunctionName', 'oploop_pred_5b');
set_param([model_name '/PREDICTOR'], 'Parameters', [file_model ', ' dato_rf]);
set_param([model_name '/PREDICTOR'], 'BackgroundColor', 'yellow');

% --- Demux después del predictor ---
add_block('simulink/Signal Routing/Demux', [model_name '/U_v']);
set_param([model_name '/U_v'], 'Position', [340, 195, 345, 305]);
set_param([model_name '/U_v'], 'Outputs', '2');

% --- Selector para pred:perfiles ---
add_block('simulink/Signal Routing/Selector', [model_name '/pred:perfiles']);
set_param([model_name '/pred:perfiles'], 'Position', [560, 100, 600, 130]);
set_param([model_name '/pred:perfiles'], 'InputPortWidth', '400');
set_param([model_name '/pred:perfiles'], 'IndexMode', 'One-based');
set_param([model_name '/pred:perfiles'], 'Indices', '1:398');

% --- LP module (S-Function 3) ---
lp_pos = [465, 195, 545, 305];
add_block('simulink/User-Defined Functions/S-Function', [model_name '/LP module']);
set_param([model_name '/LP module'], 'Position', lp_pos);
set_param([model_name '/LP module'], 'FunctionName', 'LP_module_3');
lp_params = sprintf('%s, %s, %s, %s, %s, %s', ...
    benCV_lp, costMV_lp, limit_u, limits_y, limit_Du, file_model);
set_param([model_name '/LP module'], 'Parameters', lp_params);

% --- Demux de LP module (Y & U targets) ---
add_block('simulink/Signal Routing/Demux', [model_name '/Y & U targets']);
set_param([model_name '/Y & U targets'], 'Position', [565, 200, 570, 300]);
set_param([model_name '/Y & U targets'], 'Outputs', '2');

% --- Mux para entrada al DMC ---
add_block('simulink/Signal Routing/Mux', [model_name '/U_v1']);
set_param([model_name '/U_v1'], 'Position', [610, 193, 615, 312]);
set_param([model_name '/U_v1'], 'Inputs', '3');

% --- DMC Controller (S-Function 2) ---
dmc_pos = [645, 195, 725, 305];
add_block('simulink/User-Defined Functions/S-Function', [model_name '/DMC']);
set_param([model_name '/DMC'], 'Position', dmc_pos);
set_param([model_name '/DMC'], 'FunctionName', 'dmc_ontroller_3');
dmc_params = sprintf('%s, %s, %s, %s, %s, %s, %s', ...
    weights_y, weights_u, eqce_Du, ramp_sp, ramprate, limits_y, file_model);
set_param([model_name '/DMC'], 'Parameters', dmc_params);
set_param([model_name '/DMC'], 'BackgroundColor', 'yellow');

% --- Unit Delay después de DMC ---
add_block('simulink/Discrete/Unit Delay', [model_name '/u(k-1)']);
set_param([model_name '/u(k-1)'], 'Position', [745, 287, 785, 323]);
set_param([model_name '/u(k-1)'], 'SampleTime', '3');

%% ========================================================================
%  CREACIÓN DE BLOQUES - SECCIÓN INFERIOR (PROCESO Y SALIDAS)
% =========================================================================

% --- PROCESO CONTINUO (bloque grande gris) ---
proceso_x = 820; proceso_y = 200;
proceso_w = 170; proceso_h = 200;

% Subsistema para el proceso
add_block('built-in/Subsystem', [model_name '/PROCESO CONTINUO']);
set_param([model_name '/PROCESO CONTINUO'], ...
    'Position', [proceso_x, proceso_y, proceso_x+proceso_w, proceso_y+proceso_h]);
set_param([model_name '/PROCESO CONTINUO'], 'BackgroundColor', 'lightBlue');

% Eliminar bloques por defecto del subsistema
delete_line([model_name '/PROCESO CONTINUO'], 'In1/1', 'Out1/1');
delete_block([model_name '/PROCESO CONTINUO/In1']);
delete_block([model_name '/PROCESO CONTINUO/Out1']);

% Añadir entradas al subsistema PROCESO
add_block('simulink/Sources/In1', [model_name '/PROCESO CONTINUO/U']);
set_param([model_name '/PROCESO CONTINUO/U'], 'Position', [30, 80, 60, 100]);

add_block('simulink/Sources/In1', [model_name '/PROCESO CONTINUO/D']);
set_param([model_name '/PROCESO CONTINUO/D'], 'Position', [30, 240, 60, 260]);
set_param([model_name '/PROCESO CONTINUO/D'], 'Port', '2');

% Añadir bloques LTI System dentro del proceso
add_block('simulink/Continuous/LTI System', [model_name '/PROCESO CONTINUO/LTI_U']);
set_param([model_name '/PROCESO CONTINUO/LTI_U'], 'Position', [120, 65, 200, 115]);
set_param([model_name '/PROCESO CONTINUO/LTI_U'], 'sys', 'G_u2y');

add_block('simulink/Continuous/LTI System', [model_name '/PROCESO CONTINUO/LTI_D']);
set_param([model_name '/PROCESO CONTINUO/LTI_D'], 'Position', [120, 225, 200, 275]);
set_param([model_name '/PROCESO CONTINUO/LTI_D'], 'sys', 'G_d2y');

% Suma dentro del proceso
add_block('simulink/Math Operations/Sum', [model_name '/PROCESO CONTINUO/Sum']);
set_param([model_name '/PROCESO CONTINUO/Sum'], 'Position', [250, 135, 280, 165]);
set_param([model_name '/PROCESO CONTINUO/Sum'], 'Inputs', '++');

% Salida del subsistema
add_block('simulink/Sinks/Out1', [model_name '/PROCESO CONTINUO/Y']);
set_param([model_name '/PROCESO CONTINUO/Y'], 'Position', [330, 143, 360, 157]);

% Conexiones dentro del PROCESO CONTINUO
add_line([model_name '/PROCESO CONTINUO'], 'U/1', 'LTI_U/1');
add_line([model_name '/PROCESO CONTINUO'], 'D/1', 'LTI_D/1');
add_line([model_name '/PROCESO CONTINUO'], 'LTI_U/1', 'Sum/1');
add_line([model_name '/PROCESO CONTINUO'], 'LTI_D/1', 'Sum/2');
add_line([model_name '/PROCESO CONTINUO'], 'Sum/1', 'Y/1');

% --- Demux después del proceso ---
add_block('simulink/Signal Routing/Demux', [model_name '/U_v2']);
set_param([model_name '/U_v2'], 'Position', [1010, 223, 1015, 287]);
set_param([model_name '/U_v2'], 'Outputs', '2');

% --- Generadores de perturbaciones (Random Number) ---
add_block('simulink/Sources/Random Number', [model_name '/Randm7']);
set_param([model_name '/Randm7'], 'Position', [830, 405, 860, 435]);
set_param([model_name '/Randm7'], 'SampleTime', '3');

add_block('simulink/Sources/Random Number', [model_name '/Randm6']);
set_param([model_name '/Randm6'], 'Position', [830, 485, 860, 515]);
set_param([model_name '/Randm6'], 'SampleTime', '3');

% --- Mux para perturbaciones ---
add_block('simulink/Signal Routing/Mux', [model_name '/Mux_D']);
set_param([model_name '/Mux_D'], 'Position', [900, 437, 905, 473]);
set_param([model_name '/Mux_D'], 'Inputs', '2');

% --- Gain para amplificar perturbaciones ---
add_block('simulink/Math Operations/Gain', [model_name '/Gain']);
set_param([model_name '/Gain'], 'Position', [930, 440, 960, 470]);
set_param([model_name '/Gain'], 'Gain', '1');

%% ========================================================================
%  BLOQUES DE SALIDA Y VISUALIZACIÓN
% =========================================================================

% --- Scope salida_yk ---
add_block('simulink/Sinks/Scope', [model_name '/salida_yk']);
set_param([model_name '/salida_yk'], 'Position', [1190, 79, 1220, 121]);

% --- To Workspace: Salidas ---
add_block('simulink/Sinks/To Workspace', [model_name '/Salidas']);
set_param([model_name '/Salidas'], 'Position', [1130, 228, 1190, 252]);
set_param([model_name '/Salidas'], 'VariableName', 'salidas');
set_param([model_name '/Salidas'], 'SaveFormat', 'Timeseries');

% --- To Workspace: perturbaciones ---
add_block('simulink/Sinks/To Workspace', [model_name '/perturbaciones']);
set_param([model_name '/perturbaciones'], 'Position', [1130, 318, 1190, 342]);
set_param([model_name '/perturbaciones'], 'VariableName', 'perturbaciones');
set_param([model_name '/perturbaciones'], 'SaveFormat', 'Timeseries');

% --- To Workspace: Manipuladas ---
add_block('simulink/Sinks/To Workspace', [model_name '/Manipuladas']);
set_param([model_name '/Manipuladas'], 'Position', [1130, 373, 1190, 397]);
set_param([model_name '/Manipuladas'], 'VariableName', 'manipuladas');
set_param([model_name '/Manipuladas'], 'SaveFormat', 'Timeseries');

% --- Display blocks para targets ---
add_block('simulink/Sinks/Display', [model_name '/U targets']);
set_param([model_name '/U targets'], 'Position', [605, 430, 695, 460]);

add_block('simulink/Sinks/Display', [model_name '/Y targets']);
set_param([model_name '/Y targets'], 'Position', [605, 510, 695, 540]);

% --- Display blocks para valores medidos ---
add_block('simulink/Sinks/Display', [model_name '/yk_hat']);
set_param([model_name '/yk_hat'], 'Position', [390, 425, 480, 455]);

add_block('simulink/Sinks/Display', [model_name '/d_hat']);
set_param([model_name '/d_hat'], 'Position', [390, 495, 480, 525]);

add_block('simulink/Sinks/Display', [model_name '/yk']);
set_param([model_name '/yk'], 'Position', [390, 560, 480, 590]);

% --- Display para ep(k) ---
add_block('simulink/Sinks/Display', [model_name '/ep(k)']);
set_param([model_name '/ep(k)'], 'Position', [605, 620, 695, 650]);
set_param([model_name '/ep(k)'], 'Decimation', '1');

% --- Display para ep(k)_1 y ep(k)_2 ---
add_block('simulink/Sinks/Display', [model_name '/ep(k)_1']);
set_param([model_name '/ep(k)_1'], 'Position', [605, 665, 695, 695]);

add_block('simulink/Sinks/Display', [model_name '/ep(k)_2']);
set_param([model_name '/ep(k)_2'], 'Position', [605, 710, 695, 740]);

%% ========================================================================
%  CONEXIONES PRINCIPALES DEL MODELO
% =========================================================================

% Conexión feedback loop principal (salida_yk -> y(k))
add_line(model_name, 'PROCESO CONTINUO/1', 'U_v2/1', 'autorouting', 'on');
add_line(model_name, 'U_v2/1', 'salida_yk/1', 'autorouting', 'on');

% Branch del feedback
add_line(model_name, 'U_v2/1', 'y(k)/1', 'autorouting', 'on');

% y(k) -> delay -> PREDICTOR
add_line(model_name, 'y(k)/1', 'delay/1', 'autorouting', 'on');
add_line(model_name, 'delay/1', 'PREDICTOR/1', 'autorouting', 'on');

% PREDICTOR -> Demux U_v
add_line(model_name, 'PREDICTOR/1', 'U_v/1', 'autorouting', 'on');

% U_v/1 (predicciones) -> pred:perfiles y LP module
add_line(model_name, 'U_v/1', 'pred:perfiles/1', 'autorouting', 'on');
add_line(model_name, 'U_v/1', 'LP module/1', 'autorouting', 'on');

% U_v/2 (y(k-1)) -> LP module
add_line(model_name, 'U_v/2', 'LP module/2', 'autorouting', 'on');

% pred:perfiles -> DMC (entrada 1 del mux U_v1)
add_line(model_name, 'pred:perfiles/1', 'U_v1/1', 'autorouting', 'on');

% LP module -> Demux Y & U targets
add_line(model_name, 'LP module/1', 'Y & U targets/1', 'autorouting', 'on');

% Y & U targets -> DMC (entradas 2 y 3 del mux U_v1)
add_line(model_name, 'Y & U targets/1', 'U_v1/2', 'autorouting', 'on');
add_line(model_name, 'Y & U targets/2', 'U_v1/3', 'autorouting', 'on');

% U_v1 (mux completo) -> DMC
add_line(model_name, 'U_v1/1', 'DMC/1', 'autorouting', 'on');

% DMC -> u(k-1) delay
add_line(model_name, 'DMC/1', 'u(k-1)/1', 'autorouting', 'on');

% u(k-1) -> LP module (entrada 3), PREDICTOR (entrada 2), y PROCESO
add_line(model_name, 'u(k-1)/1', 'LP module/3', 'autorouting', 'on');
add_line(model_name, 'u(k-1)/1', 'PREDICTOR/2', 'autorouting', 'on');
add_line(model_name, 'u(k-1)/1', 'PROCESO CONTINUO/1', 'autorouting', 'on');

% Perturbaciones: Randm7 y Randm6 -> Mux_D -> Gain -> PROCESO
add_line(model_name, 'Randm7/1', 'Mux_D/1', 'autorouting', 'on');
add_line(model_name, 'Randm6/1', 'Mux_D/2', 'autorouting', 'on');
add_line(model_name, 'Mux_D/1', 'Gain/1', 'autorouting', 'on');
add_line(model_name, 'Gain/1', 'PROCESO CONTINUO/2', 'autorouting', 'on');

% Conexiones a displays y scopes
add_line(model_name, 'U_v2/1', 'Salidas/1', 'autorouting', 'on');
add_line(model_name, 'U_v2/2', 'perturbaciones/1', 'autorouting', 'on');
add_line(model_name, 'u(k-1)/1', 'Manipuladas/1', 'autorouting', 'on');

% Targets a displays
add_line(model_name, 'Y & U targets/2', 'U targets/1', 'autorouting', 'on');
add_line(model_name, 'Y & U targets/1', 'Y targets/1', 'autorouting', 'on');

% Salidas medidas a displays
add_line(model_name, 'U_v/2', 'yk_hat/1', 'autorouting', 'on');
add_line(model_name, 'Gain/1', 'd_hat/1', 'autorouting', 'on');
add_line(model_name, 'U_v2/1', 'yk/1', 'autorouting', 'on');

%% ========================================================================
%  AJUSTES FINALES
% =========================================================================

% Autoarreglar el layout
Simulink.BlockDiagram.arrangeSystem(model_name);

% Guardar el modelo
save_system(model_name);

fprintf('\n========================================\n');
fprintf('Modelo Simulink creado exitosamente!\n');
fprintf('Nombre: %s.slx\n', model_name);
fprintf('========================================\n');
fprintf('\nEl modelo está listo para simular.\n');
fprintf('Presiona el botón Run en Simulink para ejecutar.\n\n');
