% ============================================================================
% SCRIPT PARA ARREGLAR ERRORES DE DIMENSIÓN EN EL MODELO
% ============================================================================
clc; close all;

% Cargar modelo y variables
load('modelo_2y1u1d.mat');

mdl = 'CalcinadoraYesoSimu';

if ~bdIsLoaded(mdl)
    open_system(mdl);
end

fprintf('Diagnosticando errores en el modelo...\n\n');

%% OPCIÓN 1: Verificar bloques LTI System
fprintf('=== VERIFICANDO BLOQUES LTI SYSTEM ===\n');

% Buscar todos los bloques LTI System en el modelo
lti_blocks = find_system(mdl, 'BlockType', 'TransferFcn');
ss_blocks = find_system(mdl, 'BlockType', 'StateSpace');
lti_ss = find_system(mdl, 'BlockType', 'DiscreteStateSpace');

fprintf('Bloques encontrados:\n');
fprintf('  Transfer Functions: %d\n', length(lti_blocks));
fprintf('  State-Space: %d\n', length(ss_blocks));
fprintf('  Discrete State-Space: %d\n', length(lti_ss));

%% SOLUCIÓN: Información sobre cómo corregir
fprintf('\n=== SOLUCIÓN AL PROBLEMA ===\n\n');

fprintf('El error ocurre porque los bloques LTI System tienen problemas de dimensión.\n\n');

fprintf('OPCIÓN A - Usar bloques Discrete Transfer Fcn individuales:\n');
fprintf('-----------------------------------------------------------\n');
fprintf('Para G_u2y (1 entrada U -> 2 salidas [Y1, Y2]):\n');
fprintf('  1. Bloque TF_U_Y1:\n');
fprintf('     Numerator: [0.006316 0.003108]\n');
fprintf('     Denominator: [1 -0.9686]\n');
fprintf('     Sample time: 3\n');
fprintf('     Input delay: 3 (z^-3)\n\n');

fprintf('  2. Bloque TF_U_Y2:\n');
fprintf('     Numerator: [0.005156 0.01027]\n');
fprintf('     Denominator: [1 -0.9919]\n');
fprintf('     Sample time: 3\n');
fprintf('     Input delay: 15 (z^-15)\n\n');

fprintf('Para G_d2y (2 entradas D -> 2 salidas [Y1, Y2]):\n');
fprintf('  3. Bloque TF_D1_Y1:\n');
fprintf('     Numerator: [-0.04579]\n');
fprintf('     Denominator: [1 -0.9542]\n');
fprintf('     Sample time: 3\n');
fprintf('     Input delay: 10 (z^-10)\n\n');

fprintf('  4. Bloque TF_D2_Y2:\n');
fprintf('     Numerator: [-0.01739]\n');
fprintf('     Denominator: [1 -0.9876]\n');
fprintf('     Sample time: 3\n');
fprintf('     Input delay: 20 (z^-20)\n\n');

fprintf('Conexiones:\n');
fprintf('  - U (escalar) -> TF_U_Y1 -> Y1\n');
fprintf('  - U (escalar) -> TF_U_Y2 -> Y2\n');
fprintf('  - D (vector [2x1]) -> Demux -> D1 -> TF_D1_Y1 -> Y1\n');
fprintf('  - D (vector [2x1]) -> Demux -> D2 -> TF_D2_Y2 -> Y2\n');
fprintf('  - Sumar Y1 de U y Y1 de D1\n');
fprintf('  - Sumar Y2 de U y Y2 de D2\n');
fprintf('  - Mux final -> Y (vector [2x1])\n\n');

fprintf('OPCIÓN B - Expandir G_d2y a matriz 2x2 completa:\n');
fprintf('------------------------------------------------\n');
fprintf('Actualmente G_d2y solo tiene efecto de D1->Y1 y D2->Y2.\n');
fprintf('Si necesitas efectos cruzados (D1->Y2, D2->Y1), debes agregarlos\n');
fprintf('en ModeladoCalcinadoYeso.m antes de crear G_d2y.\n\n');

%% CÓDIGO PARA VERIFICAR SUBSISTEMAS
fprintf('=== VERIFICANDO SUBSISTEMAS ===\n');
subsystems = find_system(mdl, 'BlockType', 'SubSystem');
for i = 1:length(subsystems)
    if ~contains(subsystems{i}, 'LTI_System') && ~contains(subsystems{i}, '/S-Function')
        fprintf('Subsistema: %s\n', subsystems{i});
    end
end

fprintf('\n=== RECOMENDACIÓN ===\n');
fprintf('Edita manualmente el subsistema que causa el error:\n');
fprintf('1. Doble clic en el subsistema con error\n');
fprintf('2. Reemplaza los bloques LTI System por Transfer Fcn Discrete\n');
fprintf('3. Usa las configuraciones mostradas arriba\n');
fprintf('4. Conecta correctamente con Demux y Mux\n\n');

fprintf('O ejecuta: crear_simulink_final.m para crear un modelo nuevo\n');
fprintf('desde cero con la configuración correcta.\n\n');
