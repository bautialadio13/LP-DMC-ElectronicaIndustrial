% ============================================================================
% SCRIPT SIMPLE PARA CONSTRUIR MODELO SIMULINK DMC-LP
% ============================================================================
clc; clear; close all;

% Generar modelo DMC si no existe
if ~exist('modelo_2y1u1d.mat', 'file')
    fprintf('Generando modelo DMC...\n');
    run('ModeladoCalcinadoYeso.m');
end

% Cargar modelo
load('modelo_2y1u1d.mat');

% Nombre del modelo
mdl = 'DMC_Yeso';

% Eliminar modelo anterior
if bdIsLoaded(mdl)
    close_system(mdl, 0);
end
if exist([mdl '.slx'], 'file')
    delete([mdl '.slx']);
end

% Crear nuevo modelo
fprintf('\nCreando modelo Simulink...\n');
new_system(mdl);

% Configurar solver ANTES de abrir
set_param(mdl, 'SolverType', 'Fixed-step');
set_param(mdl, 'Solver', 'FixedStepDiscrete');
set_param(mdl, 'FixedStep', '3');
set_param(mdl, 'StopTime', '3000');
set_param(mdl, 'SimulationCommand', 'stop');  % Evitar inicio automático

% Ahora sí abrir
open_system(mdl);

%% PARÁMETROS
file_model = '''modelo_2y1u1d.mat''';
weights_y = '[1; 1]';
weights_u = '[0.1]';
eqce_Du = '[1e-6]';
ramp_sp = '[360]';
ramprate = '[0.1]';
limits_y = '[400; 100; 200; 50]';
benCV_lp = '[100; 0]';
costMV_lp = '[1]';
limit_u = '[100; 0]';
limit_Du = '[5]';
dato_rf = '[0.5; 0.5]';

%% SUBSISTEMA PROCESO
fprintf('Creando subsistema PROCESO...\n');
add_block('built-in/Subsystem', [mdl '/PROCESO']);
set_param([mdl '/PROCESO'], 'Position', [820, 200, 990, 400]);
set_param([mdl '/PROCESO'], 'BackgroundColor', 'lightBlue');

% Limpiar subsistema
try
    Simulink.SubSystem.deleteContents([mdl '/PROCESO']);
catch
    % Si no funciona, eliminar líneas y bloques manualmente
end

% Entradas
add_block('simulink/Ports & Subsystems/In1', [mdl '/PROCESO/U']);
set_param([mdl '/PROCESO/U'], 'Position', [30, 80, 60, 100]);
add_block('simulink/Ports & Subsystems/In1', [mdl '/PROCESO/D']);
set_param([mdl '/PROCESO/D'], 'Position', [30, 240, 60, 260]);
set_param([mdl '/PROCESO/D'], 'Port', '2');

% TF para U->Y1
add_block('simulink/Discrete/Discrete Transfer Fcn', [mdl '/PROCESO/TF_U_Y1']);
set_param([mdl '/PROCESO/TF_U_Y1'], 'Position', [120, 50, 200, 90]);
set_param([mdl '/PROCESO/TF_U_Y1'], 'Numerator', 'G_u2y.Numerator{1,1}');
set_param([mdl '/PROCESO/TF_U_Y1'], 'Denominator', 'G_u2y.Denominator{1,1}');
set_param([mdl '/PROCESO/TF_U_Y1'], 'SampleTime', '3');

% TF para U->Y2
add_block('simulink/Discrete/Discrete Transfer Fcn', [mdl '/PROCESO/TF_U_Y2']);
set_param([mdl '/PROCESO/TF_U_Y2'], 'Position', [120, 130, 200, 170]);
set_param([mdl '/PROCESO/TF_U_Y2'], 'Numerator', 'G_u2y.Numerator{2,1}');
set_param([mdl '/PROCESO/TF_U_Y2'], 'Denominator', 'G_u2y.Denominator{2,1}');
set_param([mdl '/PROCESO/TF_U_Y2'], 'SampleTime', '3');

% Demux D
add_block('simulink/Signal Routing/Demux', [mdl '/PROCESO/Demux_D']);
set_param([mdl '/PROCESO/Demux_D'], 'Position', [80, 235, 85, 265]);
set_param([mdl '/PROCESO/Demux_D'], 'Outputs', '2');

% TF para D1->Y1
add_block('simulink/Discrete/Discrete Transfer Fcn', [mdl '/PROCESO/TF_D1_Y1']);
set_param([mdl '/PROCESO/TF_D1_Y1'], 'Position', [120, 210, 200, 250]);
set_param([mdl '/PROCESO/TF_D1_Y1'], 'Numerator', 'G_d2y.Numerator{1,1}');
set_param([mdl '/PROCESO/TF_D1_Y1'], 'Denominator', 'G_d2y.Denominator{1,1}');
set_param([mdl '/PROCESO/TF_D1_Y1'], 'SampleTime', '3');

% TF para D2->Y2
add_block('simulink/Discrete/Discrete Transfer Fcn', [mdl '/PROCESO/TF_D2_Y2']);
set_param([mdl '/PROCESO/TF_D2_Y2'], 'Position', [120, 290, 200, 330]);
set_param([mdl '/PROCESO/TF_D2_Y2'], 'Numerator', 'G_d2y.Numerator{2,2}');
set_param([mdl '/PROCESO/TF_D2_Y2'], 'Denominator', 'G_d2y.Denominator{2,2}');
set_param([mdl '/PROCESO/TF_D2_Y2'], 'SampleTime', '3');

% Sumas
add_block('simulink/Math Operations/Sum', [mdl '/PROCESO/Sum_Y1']);
set_param([mdl '/PROCESO/Sum_Y1'], 'Position', [250, 60, 280, 90]);
set_param([mdl '/PROCESO/Sum_Y1'], 'Inputs', '++');

add_block('simulink/Math Operations/Sum', [mdl '/PROCESO/Sum_Y2']);
set_param([mdl '/PROCESO/Sum_Y2'], 'Position', [250, 210, 280, 240]);
set_param([mdl '/PROCESO/Sum_Y2'], 'Inputs', '++');

% Mux salida
add_block('simulink/Signal Routing/Mux', [mdl '/PROCESO/Mux_Y']);
set_param([mdl '/PROCESO/Mux_Y'], 'Position', [310, 128, 315, 172]);
set_param([mdl '/PROCESO/Mux_Y'], 'Inputs', '2');

% Salida
add_block('simulink/Ports & Subsystems/Out1', [mdl '/PROCESO/Y']);
set_param([mdl '/PROCESO/Y'], 'Position', [350, 143, 380, 157]);

% Conexiones internas
add_line([mdl '/PROCESO'], 'U/1', 'TF_U_Y1/1');
add_line([mdl '/PROCESO'], 'U/1', 'TF_U_Y2/1');
add_line([mdl '/PROCESO'], 'D/1', 'Demux_D/1');
add_line([mdl '/PROCESO'], 'Demux_D/1', 'TF_D1_Y1/1');
add_line([mdl '/PROCESO'], 'Demux_D/2', 'TF_D2_Y2/1');
add_line([mdl '/PROCESO'], 'TF_U_Y1/1', 'Sum_Y1/1');
add_line([mdl '/PROCESO'], 'TF_D1_Y1/1', 'Sum_Y1/2');
add_line([mdl '/PROCESO'], 'TF_U_Y2/1', 'Sum_Y2/1');
add_line([mdl '/PROCESO'], 'TF_D2_Y2/1', 'Sum_Y2/2');
add_line([mdl '/PROCESO'], 'Sum_Y1/1', 'Mux_Y/1');
add_line([mdl '/PROCESO'], 'Sum_Y2/1', 'Mux_Y/2');
add_line([mdl '/PROCESO'], 'Mux_Y/1', 'Y/1');

%% PERTURBACIONES
fprintf('Creando generadores de perturbación...\n');
add_block('simulink/Sources/Random Number', [mdl '/Rand1']);
set_param([mdl '/Rand1'], 'Position', [650, 405, 680, 435]);
set_param([mdl '/Rand1'], 'Mean', '0');
set_param([mdl '/Rand1'], 'Variance', '0.01');
set_param([mdl '/Rand1'], 'SampleTime', '3');

add_block('simulink/Sources/Random Number', [mdl '/Rand2']);
set_param([mdl '/Rand2'], 'Position', [650, 485, 680, 515]);
set_param([mdl '/Rand2'], 'Mean', '0');
set_param([mdl '/Rand2'], 'Variance', '0.01');
set_param([mdl '/Rand2'], 'SampleTime', '3');

add_block('simulink/Signal Routing/Mux', [mdl '/Mux_D']);
set_param([mdl '/Mux_D'], 'Position', [700, 437, 705, 473]);
set_param([mdl '/Mux_D'], 'Inputs', '2');

add_block('simulink/Math Operations/Gain', [mdl '/Gain_D']);
set_param([mdl '/Gain_D'], 'Position', [730, 440, 760, 470]);
set_param([mdl '/Gain_D'], 'Gain', '0.5');

%% CONTROL INICIAL
add_block('simulink/Sources/Constant', [mdl '/U_inicial']);
set_param([mdl '/U_inicial'], 'Position', [650, 290, 680, 320]);
set_param([mdl '/U_inicial'], 'Value', '50');

add_block('simulink/Discrete/Unit Delay', [mdl '/Delay_U']);
set_param([mdl '/Delay_U'], 'Position', [745, 287, 785, 323]);
set_param([mdl '/Delay_U'], 'SampleTime', '3');
set_param([mdl '/Delay_U'], 'InitialCondition', '50');

%% S-FUNCTIONS (con cuidado)
fprintf('Creando bloques de control...\n');

% PREDICTOR
add_block('simulink/User-Defined Functions/S-Function', [mdl '/PREDICTOR']);
set_param([mdl '/PREDICTOR'], 'Position', [230, 155, 310, 285]);
set_param([mdl '/PREDICTOR'], 'FunctionName', 'oploop_pred_5b');
set_param([mdl '/PREDICTOR'], 'Parameters', [file_model ', ' dato_rf]);
set_param([mdl '/PREDICTOR'], 'BackgroundColor', 'yellow');

% LP MODULE
add_block('simulink/User-Defined Functions/S-Function', [mdl '/LP_module']);
set_param([mdl '/LP_module'], 'Position', [370, 195, 450, 305]);
set_param([mdl '/LP_module'], 'FunctionName', 'LP_module_3');
lp_params = sprintf('%s, %s, %s, %s, %s, %s', benCV_lp, costMV_lp, limit_u, limits_y, limit_Du, file_model);
set_param([mdl '/LP_module'], 'Parameters', lp_params);

% DMC
add_block('simulink/User-Defined Functions/S-Function', [mdl '/DMC']);
set_param([mdl '/DMC'], 'Position', [560, 195, 640, 305]);
set_param([mdl '/DMC'], 'FunctionName', 'dmc_ontroller_3');
dmc_params = sprintf('%s, %s, %s, %s, %s, %s, %s', weights_y, weights_u, eqce_Du, ramp_sp, ramprate, limits_y, file_model);
set_param([mdl '/DMC'], 'Parameters', dmc_params);
set_param([mdl '/DMC'], 'BackgroundColor', 'yellow');

%% DEMUX/MUX
add_block('simulink/Signal Routing/Demux', [mdl '/Demux_Pred']);
set_param([mdl '/Demux_Pred'], 'Position', [330, 205, 335, 275]);
set_param([mdl '/Demux_Pred'], 'Outputs', '2');

add_block('simulink/Signal Routing/Demux', [mdl '/Demux_LP']);
set_param([mdl '/Demux_LP'], 'Position', [470, 200, 475, 300]);
set_param([mdl '/Demux_LP'], 'Outputs', '2');

add_block('simulink/Signal Routing/Mux', [mdl '/Mux_DMC']);
set_param([mdl '/Mux_DMC'], 'Position', [530, 193, 535, 312]);
set_param([mdl '/Mux_DMC'], 'Inputs', '3');

add_block('simulink/Signal Routing/Demux', [mdl '/Demux_Y']);
set_param([mdl '/Demux_Y'], 'Position', [1010, 290, 1015, 310]);
set_param([mdl '/Demux_Y'], 'Outputs', '2');

%% SALIDAS
add_block('simulink/Sinks/Scope', [mdl '/Scope_Y']);
set_param([mdl '/Scope_Y'], 'Position', [1050, 79, 1080, 111]);

add_block('simulink/Sinks/To Workspace', [mdl '/Salidas']);
set_param([mdl '/Salidas'], 'Position', [1050, 228, 1110, 252]);
set_param([mdl '/Salidas'], 'VariableName', 'salidas');

add_block('simulink/Sinks/To Workspace', [mdl '/Manipuladas']);
set_param([mdl '/Manipuladas'], 'Position', [1050, 373, 1110, 397]);
set_param([mdl '/Manipuladas'], 'VariableName', 'manipuladas');

%% CONEXIONES
fprintf('Conectando bloques...\n');

% Pert -> Proceso
add_line(mdl, 'Rand1/1', 'Mux_D/1');
add_line(mdl, 'Rand2/1', 'Mux_D/2');
add_line(mdl, 'Mux_D/1', 'Gain_D/1');
add_line(mdl, 'Gain_D/1', 'PROCESO/2');

% Control inicial
add_line(mdl, 'U_inicial/1', 'Delay_U/1');
add_line(mdl, 'Delay_U/1', 'PROCESO/1');

% Proceso -> Salidas
add_line(mdl, 'PROCESO/1', 'Demux_Y/1');
add_line(mdl, 'Demux_Y/1', 'Scope_Y/1');
add_line(mdl, 'Demux_Y/1', 'Salidas/1');

% Lazo de control
add_line(mdl, 'Demux_Y/1', 'PREDICTOR/1');
add_line(mdl, 'Gain_D/1', 'PREDICTOR/2');
add_line(mdl, 'Delay_U/1', 'PREDICTOR/3');

add_line(mdl, 'PREDICTOR/1', 'Demux_Pred/1');
add_line(mdl, 'Demux_Pred/1', 'LP_module/1');
add_line(mdl, 'Demux_Pred/2', 'LP_module/2');
add_line(mdl, 'Delay_U/1', 'LP_module/3');

add_line(mdl, 'LP_module/1', 'Demux_LP/1');
add_line(mdl, 'Demux_Pred/1', 'Mux_DMC/1');
add_line(mdl, 'Demux_LP/1', 'Mux_DMC/2');
add_line(mdl, 'Demux_LP/2', 'Mux_DMC/3');

add_line(mdl, 'Mux_DMC/1', 'DMC/1');
add_line(mdl, 'DMC/1', 'Delay_U/1');
add_line(mdl, 'DMC/1', 'Manipuladas/1');

%% GUARDAR
fprintf('Guardando modelo...\n');
save_system(mdl);

fprintf('\n========================================\n');
fprintf('✓ Modelo creado: %s.slx\n', mdl);
fprintf('========================================\n');
fprintf('Listo para simular.\n\n');
