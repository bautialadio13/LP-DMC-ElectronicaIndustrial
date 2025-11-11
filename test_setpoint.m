%% SCRIPT PARA PROBAR DIFERENTES SETPOINTS
% Ejecutar ANTES de la simulacion

clear; clc;

% Cargar modelo DMC
load('modelo_2y1u1d.mat')

fprintf('\n========================================\n');
fprintf('CONFIGURACION DE SETPOINTS\n');
fprintf('========================================\n\n');

fprintf('FORMATO CORRECTO para ramp_sp:\n');
fprintf('  ramp_sp = [SP_Y1; SP_Y2]\n\n');

fprintf('Donde:\n');
fprintf('  SP_Y1 = Setpoint para Temperatura (°C)\n');
fprintf('  SP_Y2 = Setpoint para Humedad (%%)\n\n');

fprintf('RANGOS ALCANZABLES con el modelo actual:\n');
fprintf('  Y1 (Temperatura): 0 - 400 °C\n');
fprintf('  Y2 (Humedad):     0 - 250 %%\n\n');

fprintf('========================================\n');
fprintf('ESCENARIOS DE PRUEBA RECOMENDADOS:\n');
fprintf('========================================\n\n');

fprintf('1. OPERACION BAJA:\n');
fprintf('   ramp_sp = [160; 100]\n\n');

fprintf('2. OPERACION MEDIA:\n');
fprintf('   ramp_sp = [240; 150]\n\n');

fprintf('3. OPERACION ALTA:\n');
fprintf('   ramp_sp = [320; 200]\n\n');

fprintf('4. PRUEBA DE TRACKING (cambio de SP):\n');
fprintf('   - Ejecutar simulacion con ramp_sp = [200; 120]\n');
fprintf('   - Cambiar a ramp_sp = [280; 180]\n');
fprintf('   - Volver a simular\n\n');

fprintf('========================================\n');
fprintf('OTROS PARAMETROS IMPORTANTES:\n');
fprintf('========================================\n\n');

fprintf('ramprate = [1; 1]  -> Cambio instantaneo de SP\n');
fprintf('ramprate = [0.1; 0.1] -> Cambio suave (10%% por paso)\n\n');

fprintf('weights_y = [1; 1]  -> Igual prioridad Y1 e Y2\n');
fprintf('weights_y = [10; 1] -> Priorizar control de Y1\n\n');

fprintf('weights_u = [5] -> Penalizacion movimiento de U\n');
fprintf('weights_u = [20] -> Mayor suavidad en U\n\n');

fprintf('========================================\n\n');
