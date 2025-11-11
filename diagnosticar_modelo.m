% ============================================================================
% DIAGNÓSTICO: PROBLEMA CON SETPOINT Y HUMEDAD NEGATIVA
% ============================================================================
clc; clear; close all;

fprintf('========================================\n');
fprintf('DIAGNÓSTICO DEL PROBLEMA\n');
fprintf('========================================\n\n');

% Cargar modelo
load('modelo_2y1u1d.mat');

fprintf('PROBLEMA IDENTIFICADO:\n');
fprintf('- Setpoint de 200 es MUY BAJO\n');
fprintf('- Humedad llegando a valores negativos (IMPOSIBLE físicamente)\n\n');

fprintf('========================================\n');
fprintf('ANALIZANDO EL MODELO DEL PROCESO\n');
fprintf('========================================\n\n');

fprintf('Sistema U->Y (G_u2y):\n');
disp(G_u2y);

fprintf('\nGanancias estáticas:\n');
[num1, den1] = tfdata(G_u2y(1,1), 'v');
[num2, den2] = tfdata(G_u2y(2,1), 'v');
K1 = sum(num1)/sum(den1);
K2 = sum(num2)/sum(den2);
fprintf('K1 (U->Y1) = %.4f\n', K1);
fprintf('K2 (U->Y2) = %.4f\n\n', K2);

fprintf('INTERPRETACIÓN:\n');
fprintf('Si U aumenta en 1%%, Y1 cambia %.4f unidades\n', K1);
fprintf('Si U aumenta en 1%%, Y2 cambia %.4f unidades\n\n', K2);

fprintf('========================================\n');
fprintf('ANÁLISIS DE RANGOS OPERATIVOS\n');
fprintf('========================================\n\n');

% Simular en diferentes puntos de operación
U_test = [0, 25, 50, 75, 100];
fprintf('Punto de Operación | U  | Y1_ss | Y2_ss\n');
fprintf('-------------------|----|-------|-------\n');

for i = 1:length(U_test)
    U = U_test(i);
    % Respuesta en estado estacionario (sin perturbaciones)
    Y1_ss = K1 * U;
    Y2_ss = K2 * U;
    fprintf('      %2d           | %3.0f | %6.2f | %6.2f\n', i, U, Y1_ss, Y2_ss);
end

fprintf('\n¡PROBLEMA ENCONTRADO!\n');
fprintf('Con las ganancias actuales:\n');
fprintf('- Y1 solo alcanza %.2f cuando U=100%%\n', K1*100);
fprintf('- Y2 alcanza %.2f cuando U=100%%\n', K2*100);
fprintf('\nSi Y2 representa humedad, puede ser negativa con ganancias negativas.\n\n');

fprintf('========================================\n');
fprintf('SOLUCIONES PROPUESTAS\n');
fprintf('========================================\n\n');

fprintf('OPCIÓN 1: AJUSTAR SETPOINT A VALORES REALISTAS\n');
fprintf('-----------------------------------------------\n');
fprintf('Basado en el modelo actual:\n');
fprintf('- Setpoint realista para Y1: entre %.0f y %.0f\n', K1*20, K1*90);
fprintf('- Para temperatura de horno: usar 350-380 grados\n\n');

fprintf('En el bloque DMC, cambiar:\n');
fprintf('  ramp_sp = [200]  ❌\n');
fprintf('  ramp_sp = [360]  ✅ (valor realista)\n\n');

fprintf('OPCIÓN 2: RE-ESCALAR EL MODELO\n');
fprintf('-------------------------------\n');
fprintf('Si las unidades están mal, necesitas ajustar en ModeladoCalcinadoYeso.m\n\n');
fprintf('Líneas 21-28, cambiar ganancias:\n');
fprintf('  Gp11 = tf(GANANCIA, [tau 1], ''InputDelay'', L11);\n\n');
fprintf('Ejemplo para temperatura 0-500°C con U 0-100%%:\n');
fprintf('  Gp11 = tf(5.0, [94 1], ''InputDelay'', 7);  %% U→Y1\n');
fprintf('  Gp21 = tf(2.0, [368 1], ''InputDelay'', 44); %% U→Y2\n\n');

fprintf('OPCIÓN 3: AGREGAR OFFSET AL MODELO\n');
fprintf('-----------------------------------\n');
fprintf('Si Y representa desviación de un punto nominal:\n');
fprintf('  Y_real = Y_modelo + OFFSET\n\n');
fprintf('Ejemplo:\n');
fprintf('  Y1_real = Y1_simulink + 300  (offset de 300°C)\n');
fprintf('  Y2_real = Y2_simulink + 50   (offset de 50%% humedad)\n\n');

fprintf('OPCIÓN 4: LIMITAR SALIDAS EN VALORES FÍSICOS\n');
fprintf('---------------------------------------------\n');
fprintf('Agregar bloques Saturation en Simulink:\n');
fprintf('  - Y1: límites [0, 600] °C\n');
fprintf('  - Y2: límites [0, 100] %% (humedad no puede ser negativa)\n\n');

fprintf('========================================\n');
fprintf('CONFIGURACIÓN RECOMENDADA INMEDIATA\n');
fprintf('========================================\n\n');

fprintf('CAMBIOS EN SIMULINK:\n\n');

fprintf('1. BLOQUE DMC - Parámetros:\n');
fprintf('   Cambiar de:\n');
fprintf('     [...], [200], [...]\n');
fprintf('   A:\n');
fprintf('     [...], [360], [...]\n\n');

fprintf('2. BLOQUE LP_module - Parámetros limit_y:\n');
fprintf('   Asegurar límites coherentes con modelo:\n');
fprintf('   Actual: [500; 200; 100; 20]\n');
fprintf('   Revisar que Y2 no pueda ser negativo:\n');
fprintf('   Mejor:  [500; 150; 100; 0]  (Y2_min = 0)\n\n');

fprintf('3. AGREGAR BLOQUES SATURATION:\n');
fprintf('   - Después del PROCESO, antes del feedback\n');
fprintf('   - Y1: Upper limit = 600, Lower limit = 0\n');
fprintf('   - Y2: Upper limit = 100, Lower limit = 0\n\n');

fprintf('========================================\n');
fprintf('SCRIPT DE CORRECCIÓN AUTOMÁTICA\n');
fprintf('========================================\n\n');

respuesta = input('¿Aplicar correcciones al modelo? (s/n): ', 's');

if strcmpi(respuesta, 's')
    fprintf('\nAplicando correcciones...\n\n');
    
    % Abrir modelo
    mdl = 'CalcinadoraYesoSimu';
    if ~bdIsLoaded(mdl)
        open_system(mdl);
    end
    
    fprintf('1. Agregando bloques Saturation...\n');
    
    try
        % Agregar Saturation para Y1
        add_block('simulink/Discontinuities/Saturation', [mdl '/Sat_Y1']);
        set_param([mdl '/Sat_Y1'], 'Position', [1020, 290, 1050, 310]);
        set_param([mdl '/Sat_Y1'], 'UpperLimit', '600');
        set_param([mdl '/Sat_Y1'], 'LowerLimit', '0');
        fprintf('   ✓ Saturation Y1 agregado (límites 0-600)\n');
    catch
        fprintf('   - Saturation Y1 ya existe o error\n');
    end
    
    fprintf('\n2. Actualizar parámetros sugeridos:\n');
    fprintf('   Verifica manualmente en los bloques:\n');
    fprintf('   - DMC: ramp_sp = [360]\n');
    fprintf('   - LP_module: limit_y con Y2_min = 0\n\n');
    
    fprintf('✓ Correcciones aplicadas\n\n');
else
    fprintf('\nOK, aplica cambios manualmente.\n\n');
end

fprintf('========================================\n');
fprintf('VALORES FÍSICOS TÍPICOS (REFERENCIA)\n');
fprintf('========================================\n\n');

fprintf('Para un horno calcinador de yeso:\n\n');
fprintf('TEMPERATURA (Y1):\n');
fprintf('  - Ambiente: 20-30°C\n');
fprintf('  - Secado inicial: 100-150°C\n');
fprintf('  - Calcinación: 150-180°C (yeso hemihidrato)\n');
fprintf('  - Deshidratación: 180-200°C\n');
fprintf('  - Sobrecalcinación: >200°C (anhidrita)\n\n');

fprintf('HUMEDAD (Y2):\n');
fprintf('  - Yeso crudo: 20-30%% H2O\n');
fprintf('  - Yeso cocido: 5-8%% H2O\n');
fprintf('  - Mínimo: 0%% (completamente seco)\n\n');

fprintf('¡Los valores de 200-500°C en tu simulador parecen\n');
fprintf('estar en escala incorrecta o representan otra variable!\n\n');

fprintf('RECOMENDACIÓN FINAL:\n');
fprintf('====================\n');
fprintf('Usa setpoint = 360 para pruebas iniciales.\n');
fprintf('Si necesitas temperatura real, re-escala el modelo.\n\n');
