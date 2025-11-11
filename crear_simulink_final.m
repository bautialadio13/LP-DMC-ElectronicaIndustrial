% ============================================================================
% SCRIPT FINAL: CREAR MODELO SIMULINK SIN ERRORES DE COMPILACIÓN
% ============================================================================
clc; clear; close all;

%% GENERAR MODELO DMC
fprintf('Paso 1/4: Generando modelo DMC...\n');
if ~exist('modelo_2y1u1d.mat', 'file')
    run('ModeladoCalcinadoYeso.m');
end
load('modelo_2y1u1d.mat');
fprintf('  ✓ Modelo DMC cargado\n\n');

%% CONFIGURACIÓN
mdl = 'DMC_Sistema_Yeso';

if bdIsLoaded(mdl)
    close_system(mdl, 0);
end
if exist([mdl '.slx'], 'file')
    delete([mdl '.slx']);
end

fprintf('Paso 2/4: Creando estructura del modelo...\n');
new_system(mdl);

% Configurar ANTES de abrir (evita compilación)
set_param(mdl, 'SolverType', 'Fixed-step');
set_param(mdl, 'Solver', 'FixedStepDiscrete');
set_param(mdl, 'FixedStep', '3');
set_param(mdl, 'StopTime', '3000');

% NO abrir todavía, crear todos los bloques primero

%% PARÁMETROS COMO STRINGS
file_model_str = '''modelo_2y1u1d.mat''';

%% BLOQUES BÁSICOS (no S-functions)
fprintf('  - Creando bloques básicos...\n');

% Perturbaciones
add_block('simulink/Sources/Random Number', [mdl '/Rand1']);
set_param([mdl '/Rand1'], 'Position', [50, 400, 80, 430]);
set_param([mdl '/Rand1'], 'Mean', '0', 'Variance', '0.01', 'SampleTime', '3');

add_block('simulink/Sources/Random Number', [mdl '/Rand2']);
set_param([mdl '/Rand2'], 'Position', [50, 480, 80, 510]);
set_param([mdl '/Rand2'], 'Mean', '0', 'Variance', '0.01', 'SampleTime', '3');

add_block('simulink/Signal Routing/Mux', [mdl '/Mux_D']);
set_param([mdl '/Mux_D'], 'Position', [100, 437, 105, 473], 'Inputs', '2');

add_block('simulink/Math Operations/Gain', [mdl '/Gain_D']);
set_param([mdl '/Gain_D'], 'Position', [130, 440, 160, 470], 'Gain', '0.5');

% Control inicial
add_block('simulink/Sources/Constant', [mdl '/U_init']);
set_param([mdl '/U_init'], 'Position', [50, 280, 80, 310], 'Value', '50');

add_block('simulink/Discrete/Unit Delay', [mdl '/Delay_U']);
set_param([mdl '/Delay_U'], 'Position', [690, 275, 730, 315]);
set_param([mdl '/Delay_U'], 'SampleTime', '3', 'InitialCondition', '50');

% Demux/Mux para control
add_block('simulink/Signal Routing/Demux', [mdl '/Demux_Pred']);
set_param([mdl '/Demux_Pred'], 'Position', [330, 205, 335, 275], 'Outputs', '2');

add_block('simulink/Signal Routing/Demux', [mdl '/Demux_LP']);
set_param([mdl '/Demux_LP'], 'Position', [470, 200, 475, 300], 'Outputs', '2');

add_block('simulink/Signal Routing/Mux', [mdl '/Mux_DMC']);
set_param([mdl '/Mux_DMC'], 'Position', [530, 193, 535, 312], 'Inputs', '3');

add_block('simulink/Signal Routing/Demux', [mdl '/Demux_Y']);
set_param([mdl '/Demux_Y'], 'Position', [970, 290, 975, 310], 'Outputs', '2');

% Salidas
add_block('simulink/Sinks/Scope', [mdl '/Scope_Y']);
set_param([mdl '/Scope_Y'], 'Position', [1010, 70, 1040, 100]);

add_block('simulink/Sinks/To Workspace', [mdl '/Salidas']);
set_param([mdl '/Salidas'], 'Position', [1010, 228, 1070, 252]);
set_param([mdl '/Salidas'], 'VariableName', 'salidas', 'SaveFormat', 'Array');

add_block('simulink/Sinks/To Workspace', [mdl '/Manipuladas']);
set_param([mdl '/Salidas'], 'Position', [1010, 373, 1070, 397]);
set_param([mdl '/Manipuladas'], 'VariableName', 'manipuladas', 'SaveFormat', 'Array');

%% SUBSISTEMA PROCESO
fprintf('  - Creando subsistema PROCESO...\n');
add_block('built-in/Subsystem', [mdl '/PROCESO']);
set_param([mdl '/PROCESO'], 'Position', [800, 200, 950, 400]);
set_param([mdl '/PROCESO'], 'BackgroundColor', 'lightBlue');

% Limpiar subsistema default
Simulink.SubSystem.deleteContents([mdl '/PROCESO']);

% Crear contenido del proceso
add_block('simulink/Ports & Subsystems/In1', [mdl '/PROCESO/U']);
set_param([mdl '/PROCESO/U'], 'Position', [30, 80, 60, 100]);

add_block('simulink/Ports & Subsystems/In1', [mdl '/PROCESO/D']);
set_param([mdl '/PROCESO/D'], 'Position', [30, 240, 60, 260], 'Port', '2');

% Transfer functions
add_block('simulink/Discrete/Discrete Transfer Fcn', [mdl '/PROCESO/TF_U_Y1']);
set_param([mdl '/PROCESO/TF_U_Y1'], 'Position', [120, 40, 200, 80]);
set_param([mdl '/PROCESO/TF_U_Y1'], 'Numerator', 'G_u2y.Numerator{1,1}');
set_param([mdl '/PROCESO/TF_U_Y1'], 'Denominator', 'G_u2y.Denominator{1,1}');
set_param([mdl '/PROCESO/TF_U_Y1'], 'SampleTime', '3');

add_block('simulink/Discrete/Discrete Transfer Fcn', [mdl '/PROCESO/TF_U_Y2']);
set_param([mdl '/PROCESO/TF_U_Y2'], 'Position', [120, 120, 200, 160]);
set_param([mdl '/PROCESO/TF_U_Y2'], 'Numerator', 'G_u2y.Numerator{2,1}');
set_param([mdl '/PROCESO/TF_U_Y2'], 'Denominator', 'G_u2y.Denominator{2,1}');
set_param([mdl '/PROCESO/TF_U_Y2'], 'SampleTime', '3');

add_block('simulink/Signal Routing/Demux', [mdl '/PROCESO/Demux_D']);
set_param([mdl '/PROCESO/Demux_D'], 'Position', [80, 235, 85, 265], 'Outputs', '2');

add_block('simulink/Discrete/Discrete Transfer Fcn', [mdl '/PROCESO/TF_D1_Y1']);
set_param([mdl '/PROCESO/TF_D1_Y1'], 'Position', [120, 200, 200, 240]);
set_param([mdl '/PROCESO/TF_D1_Y1'], 'Numerator', 'G_d2y.Numerator{1,1}');
set_param([mdl '/PROCESO/TF_D1_Y1'], 'Denominator', 'G_d2y.Denominator{1,1}');
set_param([mdl '/PROCESO/TF_D1_Y1'], 'SampleTime', '3');

add_block('simulink/Discrete/Discrete Transfer Fcn', [mdl '/PROCESO/TF_D2_Y2']);
set_param([mdl '/PROCESO/TF_D2_Y2'], 'Position', [120, 280, 200, 320]);
set_param([mdl '/PROCESO/TF_D2_Y2'], 'Numerator', 'G_d2y.Numerator{2,2}');
set_param([mdl '/PROCESO/TF_D2_Y2'], 'Denominator', 'G_d2y.Denominator{2,2}');
set_param([mdl '/PROCESO/TF_D2_Y2'], 'SampleTime', '3');

add_block('simulink/Math Operations/Sum', [mdl '/PROCESO/Sum_Y1']);
set_param([mdl '/PROCESO/Sum_Y1'], 'Position', [240, 50, 270, 80], 'Inputs', '++');

add_block('simulink/Math Operations/Sum', [mdl '/PROCESO/Sum_Y2']);
set_param([mdl '/PROCESO/Sum_Y2'], 'Position', [240, 200, 270, 230], 'Inputs', '++');

add_block('simulink/Signal Routing/Mux', [mdl '/PROCESO/Mux_Y']);
set_param([mdl '/PROCESO/Mux_Y'], 'Position', [300, 118, 305, 162], 'Inputs', '2');

add_block('simulink/Ports & Subsystems/Out1', [mdl '/PROCESO/Y']);
set_param([mdl '/PROCESO/Y'], 'Position', [340, 133, 370, 147]);

% Conexiones PROCESO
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

%% S-FUNCTIONS - Crear como bloques Interpreted MATLAB Function
fprintf('  - Creando bloques S-function (Interpreted)...\n');

% PREDICTOR - 3 entradas, 1 salida
add_block('simulink/User-Defined Functions/Interpreted MATLAB Function', [mdl '/PREDICTOR']);
set_param([mdl '/PREDICTOR'], 'Position', [230, 155, 310, 285]);
set_param([mdl '/PREDICTOR'], 'BackgroundColor', 'yellow');
set_param([mdl '/PREDICTOR'], 'MATLABFunctionName', 'oploop_pred_wrapper');
set_param([mdl '/PREDICTOR'], 'OutputDimensions', '1030');  % (N*ny) outputs

% LP_module - 3 entradas, 1 salida
add_block('simulink/User-Defined Functions/Interpreted MATLAB Function', [mdl '/LP_module']);
set_param([mdl '/LP_module'], 'Position', [370, 195, 450, 305]);
set_param([mdl '/LP_module'], 'MATLABFunctionName', 'lp_wrapper');
set_param([mdl '/LP_module'], 'OutputDimensions', '3');  % ny+nu outputs

% DMC - 1 entrada, 1 salida  
add_block('simulink/User-Defined Functions/Interpreted MATLAB Function', [mdl '/DMC']);
set_param([mdl '/DMC'], 'Position', [560, 195, 640, 305]);
set_param([mdl '/DMC'], 'BackgroundColor', 'yellow');
set_param([mdl '/DMC'], 'MATLABFunctionName', 'dmc_wrapper');
set_param([mdl '/DMC'], 'OutputDimensions', '1');  % nu outputs

%% CONEXIONES PRINCIPALES
fprintf('Paso 3/4: Conectando bloques...\n');

% Perturbaciones
add_line(mdl, 'Rand1/1', 'Mux_D/1');
add_line(mdl, 'Rand2/1', 'Mux_D/2');
add_line(mdl, 'Mux_D/1', 'Gain_D/1');

% Control inicial -> Delay
add_line(mdl, 'U_init/1', 'Delay_U/1');

% Proceso
add_line(mdl, 'Delay_U/1', 'PROCESO/1');
add_line(mdl, 'Gain_D/1', 'PROCESO/2');
add_line(mdl, 'PROCESO/1', 'Demux_Y/1');

% Salidas
add_line(mdl, 'Demux_Y/1', 'Scope_Y/1');
add_line(mdl, 'Demux_Y/1', 'Salidas/1');

% Control loop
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

%% CONFIGURAR S-FUNCTIONS (DESPUÉS de conectar)
fprintf('Paso 4/4: Configurando S-functions...\n');

set_param([mdl '/PREDICTOR'], 'FunctionName', 'oploop_pred_5b');
set_param([mdl '/PREDICTOR'], 'Parameters', [file_model_str ', [0.5; 0.5]']);

set_param([mdl '/LP_module'], 'FunctionName', 'LP_module_3');
lp_p = '[100; 0], [1], [100; 0], [400; 100; 200; 50], [5], ' + file_model_str;
set_param([mdl '/LP_module'], 'Parameters', lp_p);

set_param([mdl '/DMC'], 'FunctionName', 'dmc_ontroller_3');
dmc_p = '[1; 1], [0.1], [1e-6], [360], [0.1], [400; 100; 200; 50], ' + file_model_str;
set_param([mdl '/DMC'], 'Parameters', dmc_p);

%% GUARDAR Y ABRIR
save_system(mdl);
open_system(mdl);

fprintf('\n========================================\n');
fprintf('✓ MODELO CREADO EXITOSAMENTE\n');
fprintf('========================================\n');
fprintf('Modelo: %s.slx\n', mdl);
fprintf('\nYa puedes ejecutar la simulación.\n');
fprintf('Si hay errores, verifica que:\n');
fprintf('  1. modelo_2y1u1d.mat está en el directorio\n');
fprintf('  2. Las S-functions están en el path\n\n');
