%% CONFIGURACION OPTIMA DEL LP PARA CALCINACION DE YESO
% 
% OBJETIVO:
%   - Y1 (Temp. Producto): Mantener entre 145-160°C (calcinacion optima)
%   - Y2 (Temp. Gases):    Minimizar (eficiencia energetica)
%
% ESTRATEGIA:
%   - Restricciones estrictas en Y1: [145, 160]
%   - Funcion objetivo: Minimizar Y2 (menor temp gases = menos energia)

clear; clc;

fprintf('\n========================================\n');
fprintf('CONFIGURACION LP PARA OPTIMIZACION\n');
fprintf('========================================\n\n');

fprintf('OBJETIVO DEL SISTEMA:\n');
fprintf('  Y1 (Temperatura Producto): 145-160°C (zona optima deshidratacion)\n');
fprintf('  Y2 (Temperatura Gases):    MINIMIZAR (eficiencia energetica)\n\n');

fprintf('----------------------------------------\n');
fprintf('PARAMETROS PARA EL BLOQUE LP_module:\n');
fprintf('----------------------------------------\n\n');

%% 1. LIMITES DE SALIDAS (limit_y)
fprintf('1. Operating limits for y:\n');
fprintf('   limit_y = [160; 400; 145; 0]\n\n');
fprintf('   Explicacion:\n');
fprintf('     limit_y(1) = 160  -> Y1_max (no superar 160°C en producto)\n');
fprintf('     limit_y(2) = 400  -> Y2_max (limite alto, no restrictivo)\n');
fprintf('     limit_y(3) = 145  -> Y1_min (minimo 145°C para calcinar)\n');
fprintf('     limit_y(4) = 0    -> Y2_min (temperatura minima gases)\n\n');

%% 2. BENEFICIOS/COSTOS DE CVs (benCV_lp)
fprintf('2. Benefit for controlled variables:\n');
fprintf('   benCV_lp = [0; -100]\n\n');
fprintf('   Explicacion:\n');
fprintf('     benCV_lp(1) = 0    -> Y1 neutral (mantenido por restricciones)\n');
fprintf('     benCV_lp(2) = -100 -> Y2 penalizado (minimizar temperatura gases)\n\n');
fprintf('   NOTA: El LP maximiza "beneficio", entonces:\n');
fprintf('         ben=-100 para Y2 -> maximizar -100*Y2 -> MINIMIZAR Y2\n\n');

%% 3. COSTOS DE MVs (costMV_lp)
fprintf('3. Cost for manipulated variables:\n');
fprintf('   costMV_lp = [5]\n\n');
fprintf('   Explicacion:\n');
fprintf('     costMV_lp(1) = 5 -> Costo del combustible U\n');
fprintf('     (Mayor costo -> LP tiende a usar menos combustible)\n\n');

%% 4. LIMITES DE MANIPULADA (limit_u)
fprintf('4. Operating limits for u:\n');
fprintf('   limit_u = [100; 0]\n\n');
fprintf('   Explicacion:\n');
fprintf('     limit_u(1) = 100 -> U_max (100%% apertura combustible)\n');
fprintf('     limit_u(2) = 0   -> U_min (0%% apertura minima)\n\n');

%% 5. LIMITES DE INCREMENTO (limit_Du)
fprintf('5. Operating limits for Du:\n');
fprintf('   limit_Du = [10]\n\n');
fprintf('   Explicacion:\n');
fprintf('     limit_Du(1) = 10 -> Max cambio por paso: ±10%%\n\n');

fprintf('========================================\n');
fprintf('COMPORTAMIENTO ESPERADO:\n');
fprintf('========================================\n\n');

fprintf('El LP buscara:\n');
fprintf('  1. Mantener Y1 entre 145-160°C (restriccion dura)\n');
fprintf('  2. Dentro de ese rango, encontrar el U que minimice Y2\n');
fprintf('  3. Usar el minimo combustible posible (cost=5)\n\n');

fprintf('Resultado esperado:\n');
fprintf('  - Y1 oscilara cerca de 145-160°C\n');
fprintf('  - Y2 sera lo mas bajo posible compatible con mantener Y1\n');
fprintf('  - U se ajustara automaticamente para lograr esto\n\n');

fprintf('========================================\n');
fprintf('ESCENARIOS DE PRUEBA:\n');
fprintf('========================================\n\n');

fprintf('CASO 1: OPERACION NOMINAL\n');
fprintf('  Config: limit_y=[160;400;145;0], benCV_lp=[0;-100]\n');
fprintf('  Resultado: Y1~152°C (centro del rango), Y2 minimizado\n\n');

fprintf('CASO 2: PRIORIZANDO TEMPERATURA BAJA DE GASES\n');
fprintf('  Config: benCV_lp=[0;-500]  (mayor penalizacion)\n');
fprintf('  Resultado: Y2 mas bajo, Y1 podria ir al limite inferior (145°C)\n\n');

fprintf('CASO 3: RANGO MAS AMPLIO\n');
fprintf('  Config: limit_y=[170;400;140;0]\n');
fprintf('  Resultado: Mas flexibilidad, Y2 aun mas bajo\n\n');

fprintf('========================================\n');
fprintf('AJUSTE FINO:\n');
fprintf('========================================\n\n');

fprintf('Si Y2 es muy alto:\n');
fprintf('  -> Aumentar penalizacion: benCV_lp=[0;-200] o mayor\n\n');

fprintf('Si Y1 no se mantiene en rango:\n');
fprintf('  -> Verificar que limit_y=[160;400;145;0] este correcto\n');
fprintf('  -> Aumentar weights_y en DMC: weights_y=[10;1]\n\n');

fprintf('Si oscila mucho:\n');
fprintf('  -> Reducir limit_Du: limit_Du=[5] (cambios mas suaves)\n');
fprintf('  -> Aumentar weights_u en DMC: weights_u=[10]\n\n');

fprintf('========================================\n\n');

%% GENERAR COMANDO PARA COPIAR/PEGAR
fprintf('RESUMEN - Copia estos valores al bloque LP_module:\n\n');
fprintf('  Benefit for controlled variables:  [0; -100]\n');
fprintf('  Cost for manipulated variables:    [5]\n');
fprintf('  Operating limits for u:            [100; 0]\n');
fprintf('  Operating limits for y:            [160; 400; 145; 0]\n');
fprintf('  Operating limits for Du:           [10]\n\n');

fprintf('========================================\n\n');
