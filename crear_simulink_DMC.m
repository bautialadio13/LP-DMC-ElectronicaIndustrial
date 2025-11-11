% ============================================================================
% SCRIPT PARA CONSTRUIR EL MODELO SIMULINK DMC-LP
% Sistema de Control para Calcinadora de Yeso (2y-1u-2d)
% ============================================================================
clc; clear; close all;

% =========================================================================
% PASO 1: GENERAR EL ARCHIVO DEL MODELO DMC
% =========================================================================
fprintf('Generando modelo DMC...\n');
if ~exist('modelo_2y1u1d.mat', 'file')
    fprintf('Ejecutando ModeladoCalcinadoYeso.m...\n');
    run('ModeladoCalcinadoYeso.m');
else
    fprintf('modelo_2y1u1d.mat ya existe, cargándolo...\n');
    load('modelo_2y1u1d.mat');
end

% Nombre del modelo Simulink
model_name = 'DMC_LP_Control';

% Cerrar modelos previos
if bdIsLoaded(model_name)
    close_system(model_name, 0);
end
if exist([model_name '.slx'], 'file')
    delete([model_name '.slx']);
end

fprintf('\nCreando modelo Simulink...\n');

% Crear nuevo modelo
new_system(model_name);
open_system(model_name);

% Configurar solver
set_param(model_name, 'SolverType', 'Fixed-step');
set_param(model_name, 'Solver', 'FixedStepDiscrete');
set_param(model_name, 'FixedStep', '3');
set_param(model_name, 'StopTime', '3000');

%% ========================================================================
%  PARÁMETROS
% =========================================================================
file_model = '''modelo_2y1u1d.mat''';

% DMC Controller params
weights_y = '[1; 1]';
weights_u = '[0.1]';
eqce_Du = '[1e-6]';
ramp_sp = '[360]';
ramprate = '[0.1]';
limits_y = '[400; 100; 200; 50]';

% LP Module params
benCV_lp = '[100; 0]';
costMV_lp = '[1]';
limit_u = '[100; 0]';
limit_Du = '[5]';

% Predictor params
dato_rf = '[0.5; 0.5]';

%% ========================================================================
%  BLOQUES PRINCIPALES
% =========================================================================

% --- SUBSISTEMA PROCESO CONTINUO (primero) ---
add_block('built-in/Subsystem', [model_name '/PROCESO_CONTINUO']);
set_param([model_name '/PROCESO_CONTINUO'], 'Position', [820, 200, 990, 400]);
set_param([model_name '/PROCESO_CONTINUO'], 'BackgroundColor', 'lightBlue');

% Limpiar subsistema
try
    delete_line([model_name '/PROCESO_CONTINUO'], 'In1/1', 'Out1/1');
    delete_block([model_name '/PROCESO_CONTINUO/In1']);
    delete_block([model_name '/PROCESO_CONTINUO/Out1']);
catch
end

% Bloques internos del proceso
add_block('simulink/Sources/In1', [model_name '/PROCESO_CONTINUO/U']);
set_param([model_name '/PROCESO_CONTINUO/U'], 'Position', [30, 80, 60, 100]);

add_block('simulink/Sources/In1', [model_name '/PROCESO_CONTINUO/D']);
set_param([model_name '/PROCESO_CONTINUO/D'], 'Position', [30, 240, 60, 260]);
set_param([model_name '/PROCESO_CONTINUO/D'], 'Port', '2');

% Extraer funciones de transferencia individuales para cada canal
% G_u2y es 2x1 (U -> [Y1; Y2])
% G_d2y es 2x2 (D -> [Y1; Y2])

% Bloques de Transfer Function Discrete para U->Y
add_block('simulink/Discrete/Discrete Transfer Fcn', [model_name '/PROCESO_CONTINUO/TF_U_Y1']);
set_param([model_name '/PROCESO_CONTINUO/TF_U_Y1'], 'Position', [120, 50, 200, 90]);
set_param([model_name '/PROCESO_CONTINUO/TF_U_Y1'], 'Numerator', 'G_u2y.Numerator{1,1}');
set_param([model_name '/PROCESO_CONTINUO/TF_U_Y1'], 'Denominator', 'G_u2y.Denominator{1,1}');
set_param([model_name '/PROCESO_CONTINUO/TF_U_Y1'], 'SampleTime', '3');

add_block('simulink/Discrete/Discrete Transfer Fcn', [model_name '/PROCESO_CONTINUO/TF_U_Y2']);
set_param([model_name '/PROCESO_CONTINUO/TF_U_Y2'], 'Position', [120, 130, 200, 170]);
set_param([model_name '/PROCESO_CONTINUO/TF_U_Y2'], 'Numerator', 'G_u2y.Numerator{2,1}');
set_param([model_name '/PROCESO_CONTINUO/TF_U_Y2'], 'Denominator', 'G_u2y.Denominator{2,1}');
set_param([model_name '/PROCESO_CONTINUO/TF_U_Y2'], 'SampleTime', '3');

% Demux para la entrada D
add_block('simulink/Signal Routing/Demux', [model_name '/PROCESO_CONTINUO/Demux_D']);
set_param([model_name '/PROCESO_CONTINUO/Demux_D'], 'Position', [80, 235, 85, 265]);
set_param([model_name '/PROCESO_CONTINUO/Demux_D'], 'Outputs', '2');

% Bloques de Transfer Function Discrete para D->Y
add_block('simulink/Discrete/Discrete Transfer Fcn', [model_name '/PROCESO_CONTINUO/TF_D1_Y1']);
set_param([model_name '/PROCESO_CONTINUO/TF_D1_Y1'], 'Position', [120, 210, 200, 250]);
set_param([model_name '/PROCESO_CONTINUO/TF_D1_Y1'], 'Numerator', 'G_d2y.Numerator{1,1}');
set_param([model_name '/PROCESO_CONTINUO/TF_D1_Y1'], 'Denominator', 'G_d2y.Denominator{1,1}');
set_param([model_name '/PROCESO_CONTINUO/TF_D1_Y1'], 'SampleTime', '3');

add_block('simulink/Discrete/Discrete Transfer Fcn', [model_name '/PROCESO_CONTINUO/TF_D2_Y2']);
set_param([model_name '/PROCESO_CONTINUO/TF_D2_Y2'], 'Position', [120, 290, 200, 330]);
set_param([model_name '/PROCESO_CONTINUO/TF_D2_Y2'], 'Numerator', 'G_d2y.Numerator{2,2}');
set_param([model_name '/PROCESO_CONTINUO/TF_D2_Y2'], 'Denominator', 'G_d2y.Denominator{2,2}');
set_param([model_name '/PROCESO_CONTINUO/TF_D2_Y2'], 'SampleTime', '3');

% Sumas para combinar efectos
add_block('simulink/Math Operations/Sum', [model_name '/PROCESO_CONTINUO/Sum_Y1']);
set_param([model_name '/PROCESO_CONTINUO/Sum_Y1'], 'Position', [250, 60, 280, 90]);
set_param([model_name '/PROCESO_CONTINUO/Sum_Y1'], 'Inputs', '++');

add_block('simulink/Math Operations/Sum', [model_name '/PROCESO_CONTINUO/Sum_Y2']);
set_param([model_name '/PROCESO_CONTINUO/Sum_Y2'], 'Position', [250, 210, 280, 240]);
set_param([model_name '/PROCESO_CONTINUO/Sum_Y2'], 'Inputs', '++');

% Mux para salida
add_block('simulink/Signal Routing/Mux', [model_name '/PROCESO_CONTINUO/Mux_Y']);
set_param([model_name '/PROCESO_CONTINUO/Mux_Y'], 'Position', [310, 128, 315, 172]);
set_param([model_name '/PROCESO_CONTINUO/Mux_Y'], 'Inputs', '2');

add_block('simulink/Sinks/Out1', [model_name '/PROCESO_CONTINUO/Y']);
set_param([model_name '/PROCESO_CONTINUO/Y'], 'Position', [330, 143, 360, 157]);

% Conexiones internas del proceso
add_line([model_name '/PROCESO_CONTINUO'], 'U/1', 'TF_U_Y1/1');
add_line([model_name '/PROCESO_CONTINUO'], 'U/1', 'TF_U_Y2/1');
add_line([model_name '/PROCESO_CONTINUO'], 'D/1', 'Demux_D/1');
add_line([model_name '/PROCESO_CONTINUO'], 'Demux_D/1', 'TF_D1_Y1/1');
add_line([model_name '/PROCESO_CONTINUO'], 'Demux_D/2', 'TF_D2_Y2/1');
add_line([model_name '/PROCESO_CONTINUO'], 'TF_U_Y1/1', 'Sum_Y1/1');
add_line([model_name '/PROCESO_CONTINUO'], 'TF_D1_Y1/1', 'Sum_Y1/2');
add_line([model_name '/PROCESO_CONTINUO'], 'TF_U_Y2/1', 'Sum_Y2/1');
add_line([model_name '/PROCESO_CONTINUO'], 'TF_D2_Y2/1', 'Sum_Y2/2');
add_line([model_name '/PROCESO_CONTINUO'], 'Sum_Y1/1', 'Mux_Y/1');
add_line([model_name '/PROCESO_CONTINUO'], 'Sum_Y2/1', 'Mux_Y/2');
add_line([model_name '/PROCESO_CONTINUO'], 'Mux_Y/1', 'Y/1');

% --- GENERADORES DE PERTURBACIÓN ---
add_block('simulink/Sources/Random Number', [model_name '/Randm1']);
set_param([model_name '/Randm1'], 'Position', [650, 405, 680, 435]);
set_param([model_name '/Randm1'], 'Mean', '0');
set_param([model_name '/Randm1'], 'Variance', '0.01');
set_param([model_name '/Randm1'], 'SampleTime', '3');

add_block('simulink/Sources/Random Number', [model_name '/Randm2']);
set_param([model_name '/Randm2'], 'Position', [650, 485, 680, 515]);
set_param([model_name '/Randm2'], 'Mean', '0');
set_param([model_name '/Randm2'], 'Variance', '0.01');
set_param([model_name '/Randm2'], 'SampleTime', '3');

add_block('simulink/Signal Routing/Mux', [model_name '/Mux_D']);
set_param([model_name '/Mux_D'], 'Position', [700, 437, 705, 473]);
set_param([model_name '/Mux_D'], 'Inputs', '2');

add_block('simulink/Math Operations/Gain', [model_name '/Gain_D']);
set_param([model_name '/Gain_D'], 'Position', [730, 440, 760, 470]);
set_param([model_name '/Gain_D'], 'Gain', '0.5');

% --- CONSTANT para inicializar U ---
add_block('simulink/Sources/Constant', [model_name '/U_inicial']);
set_param([model_name '/U_inicial'], 'Position', [650, 290, 680, 320]);
set_param([model_name '/U_inicial'], 'Value', '50');

% --- DELAYS ---
add_block('simulink/Discrete/Unit Delay', [model_name '/Delay_U']);
set_param([model_name '/Delay_U'], 'Position', [745, 287, 785, 323]);
set_param([model_name '/Delay_U'], 'SampleTime', '3');
set_param([model_name '/Delay_U'], 'InitialCondition', '50');

% --- SCOPE y TO WORKSPACE ---
add_block('simulink/Sinks/Scope', [model_name '/Scope_Y']);
set_param([model_name '/Scope_Y'], 'Position', [1050, 79, 1080, 111]);

add_block('simulink/Sinks/To Workspace', [model_name '/Salidas']);
set_param([model_name '/Salidas'], 'Position', [1050, 228, 1110, 252]);
set_param([model_name '/Salidas'], 'VariableName', 'salidas');

add_block('simulink/Sinks/To Workspace', [model_name '/Manipuladas']);
set_param([model_name '/Manipuladas'], 'Position', [1050, 373, 1110, 397]);
set_param([model_name '/Manipuladas'], 'VariableName', 'manipuladas');

%% ========================================================================
%  BLOQUES DE CONTROL (S-Functions)
% =========================================================================

% --- LP MODULE ---
add_block('simulink/User-Defined Functions/S-Function', [model_name '/LP_module']);
set_param([model_name '/LP_module'], 'Position', [420, 195, 500, 305]);
set_param([model_name '/LP_module'], 'FunctionName', 'LP_module_3');
lp_params = sprintf('%s, %s, %s, %s, %s, %s', ...
    benCV_lp, costMV_lp, limit_u, limits_y, limit_Du, file_model);
set_param([model_name '/LP_module'], 'Parameters', lp_params);

% --- PREDICTOR ---
add_block('simulink/User-Defined Functions/S-Function', [model_name '/PREDICTOR']);
set_param([model_name '/PREDICTOR'], 'Position', [230, 155, 310, 285]);
set_param([model_name '/PREDICTOR'], 'FunctionName', 'oploop_pred_5b');
set_param([model_name '/PREDICTOR'], 'Parameters', [file_model ', ' dato_rf]);
set_param([model_name '/PREDICTOR'], 'BackgroundColor', 'yellow');

% --- DMC CONTROLLER ---
add_block('simulink/User-Defined Functions/S-Function', [model_name '/DMC']);
set_param([model_name '/DMC'], 'Position', [560, 195, 640, 305]);
set_param([model_name '/DMC'], 'FunctionName', 'dmc_ontroller_3');
dmc_params = sprintf('%s, %s, %s, %s, %s, %s, %s', ...
    weights_y, weights_u, eqce_Du, ramp_sp, ramprate, limits_y, file_model);
set_param([model_name '/DMC'], 'Parameters', dmc_params);
set_param([model_name '/DMC'], 'BackgroundColor', 'yellow');

% --- DEMUX para salida del predictor ---
add_block('simulink/Signal Routing/Demux', [model_name '/Demux_Pred']);
set_param([model_name '/Demux_Pred'], 'Position', [330, 205, 335, 275]);
set_param([model_name '/Demux_Pred'], 'Outputs', '2');

% --- DEMUX para salida LP ---
add_block('simulink/Signal Routing/Demux', [model_name '/Demux_LP']);
set_param([model_name '/Demux_LP'], 'Position', [510, 200, 515, 300]);
set_param([model_name '/Demux_LP'], 'Outputs', '2');

% --- MUX para entrada a DMC ---
add_block('simulink/Signal Routing/Mux', [model_name '/Mux_DMC']);
set_param([model_name '/Mux_DMC'], 'Position', [530, 193, 535, 312]);
set_param([model_name '/Mux_DMC'], 'Inputs', '3');

% --- DEMUX para salida del proceso ---
add_block('simulink/Signal Routing/Demux', [model_name '/Demux_Y']);
set_param([model_name '/Demux_Y'], 'Position', [1010, 290, 1015, 310]);
set_param([model_name '/Demux_Y'], 'Outputs', '2');

%% ========================================================================
%  CONEXIONES
% =========================================================================

% Perturbaciones -> Proceso
add_line(model_name, 'Randm1/1', 'Mux_D/1');
add_line(model_name, 'Randm2/1', 'Mux_D/2');
add_line(model_name, 'Mux_D/1', 'Gain_D/1');
add_line(model_name, 'Gain_D/1', 'PROCESO_CONTINUO/2');

% Control inicial -> Delay
add_line(model_name, 'U_inicial/1', 'Delay_U/1');

% Delay_U -> Proceso
add_line(model_name, 'Delay_U/1', 'PROCESO_CONTINUO/1');

% Proceso -> Demux_Y -> Salidas
add_line(model_name, 'PROCESO_CONTINUO/1', 'Demux_Y/1');
add_line(model_name, 'Demux_Y/1', 'Scope_Y/1');
add_line(model_name, 'Demux_Y/1', 'Salidas/1');

% Y -> PREDICTOR (entrada 1)
add_line(model_name, 'Demux_Y/1', 'PREDICTOR/1');

% Delay_U -> PREDICTOR (entrada 2)
add_line(model_name, 'Delay_U/1', 'PREDICTOR/2');

% Gain_D -> PREDICTOR (entrada 3)
add_line(model_name, 'Gain_D/1', 'PREDICTOR/3');

% PREDICTOR -> Demux_Pred
add_line(model_name, 'PREDICTOR/1', 'Demux_Pred/1');

% Demux_Pred -> LP_module (entradas 1 y 2)
add_line(model_name, 'Demux_Pred/1', 'LP_module/1');
add_line(model_name, 'Demux_Pred/2', 'LP_module/2');

% Delay_U -> LP_module (entrada 3)
add_line(model_name, 'Delay_U/1', 'LP_module/3');

% LP_module -> Demux_LP
add_line(model_name, 'LP_module/1', 'Demux_LP/1');

% Demux_Pred/1 -> Mux_DMC/1 (predicciones)
add_line(model_name, 'Demux_Pred/1', 'Mux_DMC/1');

% Demux_LP -> Mux_DMC (targets Y y U)
add_line(model_name, 'Demux_LP/1', 'Mux_DMC/2');
add_line(model_name, 'Demux_LP/2', 'Mux_DMC/3');

% Mux_DMC -> DMC
add_line(model_name, 'Mux_DMC/1', 'DMC/1');

% DMC -> Delay_U (feedback)
add_line(model_name, 'DMC/1', 'Delay_U/1');

% DMC -> Manipuladas
add_line(model_name, 'DMC/1', 'Manipuladas/1');

%% ========================================================================
%  GUARDAR
% =========================================================================
save_system(model_name);

fprintf('\n========================================\n');
fprintf('✓ Modelo Simulink creado: %s.slx\n', model_name);
fprintf('========================================\n');
fprintf('Ya puedes ejecutar la simulación.\n\n');
