% ============================================================================
% SCRIPT SIMPLE: PREPARAR Y EJECUTAR SIMULINK
% ============================================================================
clc; clear; close all;

%% PASO 1: Generar modelo DMC
fprintf('Generando modelo DMC...\n');
run('ModeladoCalcinadoYeso.m');

%% PASO 2: Cargar al workspace
fprintf('\nCargando modelo al workspace...\n');
load('modelo_2y1u1d.mat');

fprintf('\n========================================\n');
fprintf('✓ Workspace configurado correctamente\n');
fprintf('========================================\n');
fprintf('Variables cargadas:\n');
fprintf('  ny=%d, nu=%d, nd=%d\n', ny, nu, nd);
fprintf('  N=%d, Hp=%d, Hc=%d\n', N, Hp, Hc);
fprintf('  Ts=%.1f s\n', Ts);
fprintf('  G_u2y, G_d2y (sistemas LTI)\n\n');

fprintf('AHORA PUEDES:\n');
fprintf('1. Abrir tu modelo: open_system(''CalcinadoraYesoSimu'')\n');
fprintf('2. Ejecutar la simulación\n\n');

% Intentar abrir el modelo si existe
if exist('CalcinadoraYesoSimu.slx', 'file')
    fprintf('Abriendo modelo existente...\n');
    open_system('CalcinadoraYesoSimu');
    fprintf('\n¡Modelo listo! Presiona Run para simular.\n\n');
else
    fprintf('NOTA: No se encontró CalcinadoraYesoSimu.slx\n');
    fprintf('      Debes crear el modelo manualmente o usar el original.\n\n');
end
