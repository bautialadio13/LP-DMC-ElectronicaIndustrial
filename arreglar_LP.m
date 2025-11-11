% ============================================================================
% AJUSTAR PARÁMETROS DEL LP PARA QUE SEA FACTIBLE
% ============================================================================
clc; 

% Cargar modelo
load('modelo_2y1u1d.mat');

fprintf('========================================\n');
fprintf('DIAGNÓSTICO DEL PROBLEMA LP\n');
fprintf('========================================\n\n');

fprintf('El problema "No feasible solution" ocurre cuando:\n');
fprintf('1. Los límites son inconsistentes\n');
fprintf('2. Las restricciones son muy estrictas\n');
fprintf('3. El estado inicial está fuera de los límites\n\n');

fprintf('PARÁMETROS RECOMENDADOS:\n');
fprintf('========================\n\n');

fprintf('Para LP_module_3, los parámetros son:\n');
fprintf('  benCV_lp, costMV_lp, limit_u, limit_y, limit_Du, file_model\n\n');

fprintf('CONFIGURACIÓN SUGERIDA (más permisiva):\n\n');

fprintf('1. benCV_lp = [100; 0]     %% Beneficio de CVs (Y1 importante, Y2 no)\n');
fprintf('2. costMV_lp = [1]         %% Costo de MV (penaliza usar U)\n\n');

fprintf('3. limit_u:  [U_high; U_low]\n');
fprintf('   Actual: [100; 0]  ->  U entre 0 y 100\n');
fprintf('   MEJOR:  [100; 10] ->  U entre 10 y 100 (evita U=0)\n\n');

fprintf('4. limit_y:  [Y1_high; Y2_high; Y1_low; Y2_low]\n');
fprintf('   Actual: [400; 100; 200; 50]\n');
fprintf('   Problema: Rangos muy estrictos!\n');
fprintf('   MEJOR:  [500; 200; 100; 20]  (rangos más amplios)\n\n');

fprintf('5. limit_Du: [max_delta_u]\n');
fprintf('   Actual: [5]  ->  cambios máximos de ±5\n');
fprintf('   MEJOR:  [10] ->  permite cambios más grandes\n\n');

fprintf('========================================\n');
fprintf('SOLUCIÓN RÁPIDA:\n');
fprintf('========================================\n\n');

fprintf('Edita el bloque LP_module en Simulink:\n');
fprintf('1. Doble clic en el bloque LP_module\n');
fprintf('2. En Parameters, cambia a:\n\n');

fprintf('   [100; 0], [1], [100; 10], [500; 200; 100; 20], [10], ''modelo_2y1u1d.mat''\n\n');

fprintf('O ejecuta este comando para actualizar automáticamente:\n\n');

mdl = 'CalcinadoraYesoSimu';
if bdIsLoaded(mdl)
    try
        % Nuevos parámetros más permisivos
        new_params = '[100; 0], [1], [100; 10], [500; 200; 100; 20], [10], ''modelo_2y1u1d.mat''';
        
        % Buscar el bloque LP_module
        lp_block = find_system(mdl, 'Name', 'LP module');
        if ~isempty(lp_block)
            fprintf('Actualizando parámetros del LP_module...\n');
            set_param(lp_block{1}, 'Parameters', new_params);
            fprintf('✓ Parámetros actualizados!\n\n');
            fprintf('Ahora ejecuta la simulación nuevamente.\n\n');
        else
            fprintf('⚠️  No se encontró el bloque LP_module en el modelo.\n');
            fprintf('   Actualízalo manualmente con los parámetros de arriba.\n\n');
        end
    catch ME
        fprintf('Error al actualizar: %s\n', ME.message);
        fprintf('Actualiza manualmente en Simulink.\n\n');
    end
else
    fprintf('>> open_system(''%s'')\n', mdl);
    fprintf('Luego actualiza manualmente el bloque LP_module.\n\n');
end

fprintf('========================================\n');
fprintf('EXPLICACIÓN DE LOS LÍMITES:\n');
fprintf('========================================\n');
fprintf('limit_u = [U_max; U_min]\n');
fprintf('  Define el rango operativo de la variable manipulada U\n\n');
fprintf('limit_y = [Y1_max; Y2_max; Y1_min; Y2_min]\n');
fprintf('  Define los límites de las variables controladas\n');
fprintf('  Deben ser suficientemente amplios para que el LP encuentre solución\n\n');
fprintf('limit_Du = [max_change]\n');
fprintf('  Define cuánto puede cambiar U en cada paso\n');
fprintf('  Si es muy pequeño, el LP puede no encontrar solución factible\n\n');
