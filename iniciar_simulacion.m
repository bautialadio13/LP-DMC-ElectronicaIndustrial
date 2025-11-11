% ============================================================================
% SOLUCIÓN DEFINITIVA: Cargar variables y abrir modelo existente
% ============================================================================
clc; clear; close all;

fprintf('========================================\n');
fprintf('PREPARANDO SIMULACIÓN DMC-LP\n');
fprintf('========================================\n\n');

%% PASO 1: Generar y cargar modelo DMC
fprintf('1. Generando modelo DMC...\n');
if ~exist('modelo_2y1u1d.mat', 'file')
    run('ModeladoCalcinadoYeso.m');
else
    fprintf('   (modelo_2y1u1d.mat ya existe)\n');
end

fprintf('2. Cargando variables al workspace...\n');
load('modelo_2y1u1d.mat');

fprintf('   ✓ Variables cargadas:\n');
fprintf('     - ny=%d, nu=%d, nd=%d\n', ny, nu, nd);
fprintf('     - N=%d, Hp=%d, Hc=%d, Ts=%.1fs\n', N, Hp, Hc, Ts);
fprintf('     - G_u2y, G_d2y (modelos LTI discretos)\n\n');

%% PASO 2: Verificar S-functions
fprintf('3. Verificando S-functions...\n');
sfuncs = {'oploop_pred_5b.m', 'LP_module_3.m', 'dmc_ontroller_3.m'};
all_ok = true;
for i = 1:length(sfuncs)
    if exist(sfuncs{i}, 'file')
        fprintf('   ✓ %s\n', sfuncs{i});
    else
        fprintf('   ✗ %s NO ENCONTRADO\n', sfuncs{i});
        all_ok = false;
    end
end

if ~all_ok
    fprintf('\n⚠️  ADVERTENCIA: Faltan archivos S-function\n');
    fprintf('   Verifica que estén en el directorio actual o en el path de MATLAB\n\n');
end

%% PASO 3: Abrir modelo Simulink
fprintf('\n4. Buscando modelo Simulink...\n');

% Buscar modelos .slx en el directorio
slx_files = dir('*.slx');

if isempty(slx_files)
    fprintf('\n⚠️  NO SE ENCONTRÓ NINGÚN MODELO .slx\n\n');
    fprintf('INSTRUCCIONES PARA CREAR EL MODELO MANUALMENTE:\n');
    fprintf('================================================\n');
    fprintf('1. Abre Simulink: >> simulink\n');
    fprintf('2. Crea un nuevo modelo (Blank Model)\n');
    fprintf('3. Configura Fixed-step discrete solver, Ts=3\n\n');
    
    fprintf('4. Agrega estos bloques S-Function:\n\n');
    fprintf('   PREDICTOR:\n');
    fprintf('     - Function: oploop_pred_5b\n');
    fprintf('     - Parameters: ''modelo_2y1u1d.mat'', [0.5; 0.5]\n');
    fprintf('     - Inputs: [y(k); d(k); u(k-1)]\n\n');
    
    fprintf('   LP_module:\n');
    fprintf('     - Function: LP_module_3\n');
    fprintf('     - Parameters: [100;0], [1], [100;0], [400;100;200;50], [5], ''modelo_2y1u1d.mat''\n');
    fprintf('     - Inputs: [Y_pred_N-1; Y_pred_N-2; u(k-1)]\n\n');
    
    fprintf('   DMC:\n');
    fprintf('     - Function: dmc_ontroller_3\n');
    fprintf('     - Parameters: [1;1], [0.1], [1e-6], [360], [0.1], [400;100;200;50], ''modelo_2y1u1d.mat''\n');
    fprintf('     - Inputs: [Y_predictions; Y_targets; U_targets]\n\n');
    
    fprintf('5. Conecta según el diagrama de tu imagen\n\n');
    
else
    fprintf('   Modelos encontrados:\n');
    for i = 1:length(slx_files)
        fprintf('   %d) %s\n', i, slx_files(i).name);
    end
    
    % Abrir el primer modelo o el que se llame CalcinadoraYesoSimu
    idx = 1;
    for i = 1:length(slx_files)
        if contains(slx_files(i).name, 'Calcinadora', 'IgnoreCase', true)
            idx = i;
            break;
        end
    end
    
    modelo = slx_files(idx).name(1:end-4);  % quitar .slx
    
    fprintf('\n5. Abriendo modelo: %s\n', modelo);
    try
        open_system(modelo);
        fprintf('\n========================================\n');
        fprintf('✓ ¡MODELO ABIERTO EXITOSAMENTE!\n');
        fprintf('========================================\n');
        fprintf('\nAhora puedes:\n');
        fprintf('  1. Revisar las conexiones\n');
        fprintf('  2. Presionar el botón RUN para simular\n');
        fprintf('  3. Verificar resultados en Scope y workspace\n\n');
    catch ME
        fprintf('\n✗ Error al abrir modelo: %s\n', ME.message);
        fprintf('   Intenta abrir manualmente: open_system(''%s'')\n\n', modelo);
    end
end

fprintf('========================================\n');
fprintf('Variables en workspace:\n');
whos
fprintf('========================================\n\n');
