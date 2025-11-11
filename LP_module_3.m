function [sys,x0,str,ts] = LP_module_3(t,x,u,flag,benCV_lp,costMV_lp,limit_u,...
                                            limit_y,limit_Du,file_model)
      
% This M-file S-function attempts to execute the LP imbeded in DMCplus
% G = Ganancia del modelo (ny.nu)
% Sred = matriz reducida de rampas del modelo (nyr.nu).
% Rf = matriz de factores de rotaci�n (nyr.ny)
% cos = Costos de las manipuladas (precio o valor de las MVs) (nu)
% ben = Beneficios asociados a cada salida (precio o valor de las CVs)(ny)
% CVhigh = L�mites superiores de las CVs (ny)
% CVlow = L�mites inferiores de las CVs (ny)
% MVhigh = L�mites superiores de las MVs (nu) 
% MVlow = L�mites inferiores de las MVs (nu) 
% DUmax= L�mites de Du simple para cada MV (nu)

global ny nu Ts An1 An2 Ar         % This is just what it needs

persistent MVhigh MVlow CVhigh CVlow DUmax LPstep 
persistent LPcost Aine Aeq k f time


switch flag,
    
  case 0  % INITIALIZATION
    load(file_model)            % loads ny  nu  Ts  N  Irs  An  Ar 
    
    sizes = simsizes;
    sizes.NumContStates  = 0;
    sizes.NumDiscStates  = 0;
    sizes.NumOutputs     = nu+ny;        % targets for manipulates y controlled
    sizes.NumInputs      = 2*ny+nu;      % future output steady state [yNm2; yNm1] + manip. u(k-1).
    sizes.DirFeedthrough = 1;            % Matrix D is empty.
    sizes.NumSampleTimes = 1;

    sys = simsizes(sizes);
    x0  = [];                            % Initialize the discrete states.
    str = [];                            % Set str to an empty matrix.
    ts  = [Ts 0];                        % sample time: [period, offset]
    
% LP parameters
    ben = benCV_lp';            % controlled variable prices (vector columna)
    cos = costMV_lp';           % manipulated variable costs (vector columna) 
    LPcost = -ben'*An1 + cos';             % vector columna
    
    MVhigh = limit_u(1:nu)';             % u upper limits
    MVlow = limit_u(nu+1:nu+nu)';        % u lower limits
    DUmax = limit_Du(1:nu)';             % individual delta u limits
    LPstep = DUmax*Hc;                   % max LP change to target (nu)
    
% Separa outputs estables de rampas, para luego separar desigualdades de igualdades 
    An1r = []; An2r = []; An1e = []; CVhigh  = []; CVlow = []; % RVhigh  = []; RVlow = []; 
    for i=1:ny
      if Ar(i,i)==1,  %es rampa
          An1r = [An1r; An1(i,:)];
          An2r = [An2r; An2(i,:)];
      else            %es estable 
          An1e = [An1e; An1(i,:)];
          CVhigh = [CVhigh; limit_y(i)];         % y upper limits
          CVlow = [CVlow; limit_y(ny+i)];        % y lower limits
      end
    end
    
    Inu = eye(nu);
    Aine = [Inu; -Inu; Inu; -Inu; An1e; -An1e];   % dimension (4.nu+2.ny,nu) %antes A
    Aeq = An1r - An2r;
        
    k = 0;                               % sampling time counter
    time = [];                           % inicializar vector de tiempo
    f = [];                              % inicializar vector de costos
% 
  case 3  % COMPUTING THE TARGETS
% time
    k = k+1;
    if k > length(time)
        time(k) = k*Ts;
    end
    
% Reading open-loop ss predictions and actual manipulated variables values
    YNm2 = u(1:ny,1);            % open-loop output steady state pred.,Y(k+N-1)  -> al pone  u(..,1); da vector columna
    YNm1 = u(ny+1:2*ny,1);
    Ukm1 = u(2*ny+1:2*ny+nu,1);          % actual manipulated variable positions, U(k-1)       (vector columna)

    YNm1r = []; YNm1e = []; YNm2r = [];
    for i=1:ny,
      if Ar(i,i)==1,  %es rampa
          YNm1r = [YNm1r; YNm1(i)];
          YNm2r = [YNm2r; YNm2(i)];
      else            %es estable 
          YNm1e = [YNm1e; YNm1(i)];
      end
    end
      
    bine = [LPstep; LPstep; MVhigh-Ukm1; Ukm1-MVlow; CVhigh-YNm1e; YNm1e-CVlow];    %CVhigh-Yss; Yss-CVlow solo de salidas estables
    beq = -(YNm1r - YNm2r);  %(Yr(n-1)-Yr(n-2))+(An1r-An2r)*DUss=0 ecuacion fuente de: Aeq, beq
    
    [DUtar,fval,exitflag] = linprog(LPcost,Aine,bine,Aeq,beq);  %Si LPcost es vector columna -> DUtar es columna 
    
    % Manejo de caso sin solución factible
    if exitflag <= 0 || isempty(DUtar)
        warning('LP sin solución factible en t=%.1f. Manteniendo targets previos.', k*Ts);
        DUtar = zeros(nu,1);  % No cambiar targets
        f(k) = inf;  % Costo infinito indica problema
    else
        f(k) = fval;
    end

    Utarget = Ukm1 + DUtar;
    Ytarget = YNm1 + An1*DUtar;
    
% Renovaci�n de la salida del LP
    sys = [ Ytarget; Utarget ];
%
  case 9   % termination
    if ~isempty(time) && ~isempty(f) && length(time) == length(f)
        figure;
        plot(time,f), ylabel('LP Cost'), xlabel('time [s]');
        title('Costo del LP a lo largo del tiempo');
        grid on;
    end
    
  case {1, 2, 4 }                       % Unused flags
    sys = [];
    
  otherwise
    error(['unhandled flag = ',num2str(flag)]); % Error handling
end

