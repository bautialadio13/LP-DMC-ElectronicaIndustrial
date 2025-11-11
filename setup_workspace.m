% ============================================================================
% SCRIPT PARA ABRIR MATLAB Y CREAR EL MODELO MANUALMENTE 
% (Instrucciones paso a paso)
% ============================================================================

%% PASO 1: Generar el modelo DMC
fprintf('PASO 1: Generando modelo DMC...\n');
if ~exist('modelo_2y1u1d.mat', 'file')
    run('ModeladoCalcinadoYeso.m');
else
    fprintf('  -> modelo_2y1u1d.mat ya existe\n');
end

%% PASO 2: Cargar variables al workspace
fprintf('\nPASO 2: Cargando variables...\n');
load('modelo_2y1u1d.mat');
fprintf('  -> Variables cargadas: ny=%d, nu=%d, nd=%d, N=%d, Hp=%d, Hc=%d\n', ny, nu, nd, N, Hp, Hc);

%% PASO 3: Crear modelo Simulink base
fprintf('\nPASO 3: Creando modelo base...\n');
mdl = 'DMC_Yeso_Final';

if bdIsLoaded(mdl)
    close_system(mdl, 0);
end

if exist([mdl '.slx'], 'file')
    delete([mdl '.slx']);
end

new_system(mdl);
set_param(mdl, 'SolverType', 'Fixed-step');
set_param(mdl, 'Solver', 'FixedStepDiscrete');
set_param(mdl, 'FixedStep', '3');
set_param(mdl, 'StopTime', '3000');
save_system(mdl);
open_system(mdl);

fprintf('  -> Modelo creado: %s.slx\n', mdl);

%% INSTRUCCIONES MANUALES
fprintf('\n================================================================================\n');
fprintf('AHORA DEBES AGREGAR MANUALMENTE EN SIMULINK:\n');
fprintf('================================================================================\n\n');

fprintf('1. SUBSISTEMA PROCESO:\n');
fprintf('   - Subsystem -> nombre: PROCESO\n');
fprintf('   - Dentro agregar:\n');
fprintf('     * 2 entradas (In1=U, In2=D)\n');
fprintf('     * 4 bloques Discrete Transfer Fcn:\n');
fprintf('       - TF_U_Y1: Num=G_u2y.Numerator{1,1}, Den=G_u2y.Denominator{1,1}, Ts=3\n');
fprintf('       - TF_U_Y2: Num=G_u2y.Numerator{2,1}, Den=G_u2y.Denominator{2,1}, Ts=3\n');
fprintf('       - TF_D1_Y1: Num=G_d2y.Numerator{1,1}, Den=G_d2y.Denominator{1,1}, Ts=3\n');
fprintf('       - TF_D2_Y2: Num=G_d2y.Numerator{2,2}, Den=G_d2y.Denominator{2,2}, Ts=3\n');
fprintf('     * 1 Demux(2) para D\n');
fprintf('     * 2 Sum para Y1 e Y2\n');
fprintf('     * 1 Mux(2) para salida Y\n');
fprintf('     * 1 salida Out1\n\n');

fprintf('2. BLOQUES S-FUNCTION:\n');
fprintf('   Agrega 3 bloques S-Function con estos parámetros:\n\n');

fprintf('   A) PREDICTOR:\n');
fprintf('      Function name: oploop_pred_5b\n');
fprintf('      Parameters: ''modelo_2y1u1d.mat'', [0.5; 0.5]\n\n');

fprintf('   B) LP_module:\n');
fprintf('      Function name: LP_module_3\n');
fprintf('      Parameters: [100; 0], [1], [100; 0], [400; 100; 200; 50], [5], ''modelo_2y1u1d.mat''\n\n');

fprintf('   C) DMC:\n');
fprintf('      Function name: dmc_ontroller_3\n');
fprintf('      Parameters: [1; 1], [0.1], [1e-6], [360], [0.1], [400; 100; 200; 50], ''modelo_2y1u1d.mat''\n\n');

fprintf('3. OTROS BLOQUES:\n');
fprintf('   - 2 Random Number (Ts=3, Mean=0, Variance=0.01)\n');
fprintf('   - 1 Constant (Value=50) para U inicial\n');
fprintf('   - 1 Unit Delay (Ts=3, IC=50) para u(k-1)\n');
fprintf('   - 1 Gain (0.5) para perturbaciones\n');
fprintf('   - Demux y Mux según necesites\n');
fprintf('   - Scope y To Workspace para salidas\n\n');

fprintf('4. CONECTAR SEGÚN EL DIAGRAMA DE LA IMAGEN\n\n');

fprintf('================================================================================\n');
fprintf('O MEJOR: Usa el modelo CalcinadoraYesoSimu.slx que ya tienes\n');
fprintf('y modifica los parámetros si es necesario.\n');
fprintf('================================================================================\n\n');
