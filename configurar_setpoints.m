% ============================================================================
% SCRIPT PARA AGREGAR CAMBIOS DE CONSIGNA AL MODELO SIMULINK
% ============================================================================
clc;

mdl = 'CalcinadoraYesoSimu';

if ~bdIsLoaded(mdl)
    open_system(mdl);
end

fprintf('========================================\n');
fprintf('CONFIGURANDO CAMBIOS DE CONSIGNA\n');
fprintf('========================================\n\n');

fprintf('OPCIÓN 1: Modificar parámetro del DMC\n');
fprintf('--------------------------------------\n');
fprintf('1. Doble clic en bloque "DMC"\n');
fprintf('2. En Parameters, el 4to parámetro es ramp_sp:\n');
fprintf('   [...], [...], [...], [VALOR_SP], [...], [...], ...\n\n');
fprintf('   Ejemplo actual: [360]\n');
fprintf('   Para cambiar a 380°C: [380]\n\n');

fprintf('3. El 5to parámetro (ramprate) controla velocidad:\n');
fprintf('   [0.05] = muy lento\n');
fprintf('   [0.1]  = lento (default)\n');
fprintf('   [0.3]  = medio\n');
fprintf('   [0.5]  = rápido\n');
fprintf('   [1.0]  = instantáneo\n\n');

fprintf('OPCIÓN 2: Crear perfil de setpoints variable\n');
fprintf('----------------------------------------------\n');
fprintf('Para cambios automáticos durante la simulación:\n\n');

fprintf('1. Agregar bloque "Signal Builder" o "From Workspace"\n\n');

fprintf('2. Definir perfil de setpoints en MATLAB:\n');
fprintf('   >> t_sp = [0, 1000, 1001, 2000, 2001, 3000];  %% tiempos\n');
fprintf('   >> sp = [360, 360, 380, 380, 350, 350];       %% valores SP\n');
fprintf('   >> setpoint_profile = timeseries(sp, t_sp);\n\n');

fprintf('3. Usar bloque "From Workspace" con variable: setpoint_profile\n\n');

fprintf('4. Conectar al parámetro ramp_sp del DMC\n');
fprintf('   (requiere modificar la S-function para aceptar entrada variable)\n\n');

fprintf('OPCIÓN 3: Cambios paso a paso (RECOMENDADO)\n');
fprintf('--------------------------------------------\n');
fprintf('Para probar diferentes setpoints:\n\n');

fprintf('Escenario A - Operación normal (360°C):\n');
fprintf('  ramp_sp = [360], ramprate = [0.1]\n\n');

fprintf('Escenario B - Aumento de temperatura (380°C):\n');
fprintf('  ramp_sp = [380], ramprate = [0.2]\n\n');

fprintf('Escenario C - Reducción (340°C):\n');
fprintf('  ramp_sp = [340], ramprate = [0.15]\n\n');

fprintf('CONSEJO: Ejecuta varias simulaciones con diferentes SPs\n');
fprintf('y compara los resultados guardados en workspace.\n\n');

fprintf('========================================\n');
fprintf('EJEMPLO PRÁCTICO:\n');
fprintf('========================================\n\n');

fprintf('Para simular cambio de SP de 360 a 380°C:\n\n');
fprintf('1. Primera simulación (arranque):\n');
fprintf('   DMC params: [...], [360], [0.1], [...]\n');
fprintf('   Ejecutar hasta t=1500s\n');
fprintf('   Guardar: salidas1 = salidas; manipuladas1 = manipuladas;\n\n');

fprintf('2. Segunda simulación (nuevo SP):\n');
fprintf('   DMC params: [...], [380], [0.3], [...]\n');
fprintf('   Ejecutar 1500s adicionales\n');
fprintf('   Guardar: salidas2 = salidas; manipuladas2 = manipuladas;\n\n');

fprintf('3. Concatenar resultados:\n');
fprintf('   salidas_total = [salidas1.Data; salidas2.Data];\n');
fprintf('   figure; plot(salidas_total);\n\n');

fprintf('========================================\n');
fprintf('VALORES RECOMENDADOS DE SETPOINT:\n');
fprintf('========================================\n\n');
fprintf('Para Y1 (Temperatura):\n');
fprintf('  Mínimo operativo: 320°C\n');
fprintf('  Normal: 360°C\n');
fprintf('  Alto: 380-400°C\n');
fprintf('  Máximo seguro: 450°C\n\n');

fprintf('Nota: Y2 (humedad) no tiene setpoint directo.\n');
fprintf('      Se controla indirectamente con límites en el LP.\n\n');

fprintf('========================================\n');
fprintf('¿Quieres crear un bloque Signal Builder?\n');
fprintf('========================================\n\n');

respuesta = input('¿Agregar bloque para SP variable? (s/n): ', 's');

if strcmpi(respuesta, 's')
    fprintf('\nCreando ejemplo de perfil de setpoints...\n');
    
    % Definir perfil de ejemplo
    t_sp = [0, 500, 500.1, 1500, 1500.1, 2500, 2500.1, 3000];
    sp_values = [360, 360, 370, 370, 350, 350, 365, 365];
    
    % Crear timeseries
    setpoint_profile = timeseries(sp_values, t_sp);
    setpoint_profile.Name = 'Setpoint Y1';
    
    % Guardar
    assignin('base', 'setpoint_profile', setpoint_profile);
    
    fprintf('✓ Variable "setpoint_profile" creada en workspace\n\n');
    fprintf('Perfil definido:\n');
    fprintf('  t=0-500s:     SP = 360°C\n');
    fprintf('  t=500-1500s:  SP = 370°C (↑10°C)\n');
    fprintf('  t=1500-2500s: SP = 350°C (↓20°C)\n');
    fprintf('  t=2500-3000s: SP = 365°C (↑15°C)\n\n');
    
    figure;
    stairs(t_sp, sp_values, 'LineWidth', 2);
    grid on;
    xlabel('Tiempo [s]');
    ylabel('Setpoint Y1 [°C]');
    title('Perfil de Setpoints Variable');
    ylim([340 380]);
    
    fprintf('\nPara usar en Simulink:\n');
    fprintf('1. Agregar bloque "From Workspace"\n');
    fprintf('2. Data: setpoint_profile\n');
    fprintf('3. Conectar a entrada de referencia\n\n');
else
    fprintf('\nOK, modifica manualmente el parámetro ramp_sp en el bloque DMC.\n\n');
end

fprintf('========================================\n');
fprintf('FIN\n');
fprintf('========================================\n');
