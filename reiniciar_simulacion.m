% ============================================================================
% REINICIAR SIMULACIÓN CON CÓDIGO CORREGIDO
% ============================================================================
clc; clear; close all;

fprintf('========================================\n');
fprintf('REINICIANDO SIMULACIÓN\n');
fprintf('========================================\n\n');

% Cargar modelo
fprintf('1. Cargando modelo DMC...\n');
load('modelo_2y1u1d.mat');

% Abrir Simulink
fprintf('2. Abriendo modelo Simulink...\n');
mdl = 'CalcinadoraYesoSimu';

if bdIsLoaded(mdl)
    close_system(mdl, 0);
end

open_system(mdl);

fprintf('\n========================================\n');
fprintf('✓ LISTO PARA SIMULAR\n');
fprintf('========================================\n\n');

fprintf('MEJORAS APLICADAS:\n');
fprintf('- LP_module ahora maneja casos sin solución\n');
fprintf('- Cuando no hay solución factible, mantiene targets previos\n');
fprintf('- Evita errores de dimensión en DUtar\n\n');

fprintf('RECOMENDACIONES:\n');
fprintf('1. Verifica parámetros del LP_module:\n');
fprintf('   [100; 0], [1], [100; 10], [500; 200; 100; 20], [10], ''modelo_2y1u1d.mat''\n\n');
fprintf('2. Ejecuta la simulación\n');
fprintf('3. Si persisten problemas de factibilidad, ajusta:\n');
fprintf('   - Aumenta limit_Du (permite cambios más grandes)\n');
fprintf('   - Amplía rangos de limit_y\n');
fprintf('   - Revisa que U_inicial (Constant=50) esté dentro de límites\n\n');

fprintf('Presiona RUN en Simulink para comenzar.\n\n');
