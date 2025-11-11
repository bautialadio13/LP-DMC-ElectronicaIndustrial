function [sys,x0,str,ts] = dmc_ontroller_3(t,x,u,flag,weights_y,weights_u,eqce_Du,...
                                            ramp_sp,ramprate,limits_y,file_model)
% This M-file S-function executes the DMC controller
% 
global ny nu Ts Hp Hc Ar Ahp
persistent Q WH DMC Ukm1 SPramp Rr RVhigh RVlow 

switch flag,
    
  case 0                       % INITIALIZATION
 
    load(file_model)           % loads ny  nu  Ts  Hp  Hc  Ahp  Irs  

    % Call simsizes for a sizes structure, fill it in, and convert it to a sizes array.
    sizes = simsizes;
    sizes.NumContStates  = 0;
    sizes.NumDiscStates  = 0;
    sizes.NumOutputs     = nu;           % manipuladas u(k)
    sizes.NumInputs      = ny*(Hp+1)+ny+nu;  % (Hp+1) predictions + output and input targets
    sizes.DirFeedthrough = 1;            % Matrix D is empty. 
    sizes.NumSampleTimes = 1;

    sys = simsizes(sizes);
    x0  = [];                            % Initialize the discrete states.
    str = [];                            % Set str to an empty matrix.
    ts  = [Ts 0];                        % sample time: [period, offset]
    %
    SPramp = ramp_sp;
    Rr = ramprate;      % para Rr=0 el SP es ignorado,
                        % para Rr=1 siempre el setpoint interno = SPexterno
                        % para 0<Rr<1, el setpoint interno tiende a SPexterno 
    
    RVhigh = []; RVlow = [];
    for i=1:ny
      if Ar(i,i)==1,  %es rampa
          RVhigh = [RVhigh; limits_y(i)];         % y upper limits   
          RVlow = [RVlow; limits_y(ny+i)];        % y lower limits
       end
    end 
     
    Wcv = sqrt(weights_y);           % ny dimension vector
    Wmv = sqrt(weights_u);           % nu dimension vector
    Whh = sqrt(eqce_Du);             % nu dimension vector
    
% Weight-vector expansions according to Hp and Hc
    WCv = [];  %(ny*Hp x 1)
    for k=1:Hp
       WCv = [WCv; Wcv'];
    end
    WMv = []; %(nu*Hc x 1)
    for k=1:Hc
        WMv = [WMv; Wmv'];
    end
   
% Matrices de peso
    Q = diag(WCv);     P = diag(WMv);       WH = diag(Whh);   

% Matriz para imponer solucion LP (Matrix for LP targets for Du)
    Inu = eye(nu);
    Usum = []; %(nu x nu*Hc)
    for k=1:Hc
        Usum = [Usum, Inu];
    end
        
% Extended Dynamic Matrix
    Aex = [ Q*Ahp ; P ; WH*Usum ];
   
% Minimum Squared Solution
    DMC = (Aex'*Aex)\Aex';          % \ stands for "inverse"
    
% Inicialization previous,(k-1), manipulated values - 
    Ukm1 = zeros(nu,1);

% 
  case 3               % COMPUTE THE CONTROL MOVEMENTS
    
% Read the inputs
    yk = u(1:ny,1);
    Yopen = u(ny+1:ny*(Hp+1),1);        % predicciones a lazo abierto corregidas, desde k+1 hasta k+Hp (total: Hp predicciones)
    Ytarget = u(ny*(Hp+1)+1:ny*(Hp+2),1);    % new CV targets
    Utarget = u(ny*(Hp+2)+1:ny*(Hp+2)+nu,1); % new MV targets
    
% Targets o Set points para salidas tipo rampa
    j = 0;
    for i=1:ny, 
        if Ar(i,i)==1,
           j = j+1; 
           if yk(i)> RVhigh(j), 
               Ytarget(i) = RVhigh(j) + Rr(j)*(SPramp(j)-RVhigh(j));
           elseif yk(i) < RVlow(j),
               Ytarget(i) = RVlow(j) + Rr(j)*(SPramp(j)-RVlow(j));
           else
               Ytarget(i) = yk(i) + Rr(j)*(SPramp(j)-yk(i));
           end
        end
    end
    
% Expande las Ytarget en Hp por cada y
    YR = []; %(ny*Hp,1)
    for k=1:Hp
        YR = [YR; Ytarget];   
    end

% Closed-loop errors (predicted residuals) plus Du targets
    Er = [ Q*(YR-Yopen); zeros(nu*Hc,1); WH*(Utarget-Ukm1) ];  
    
% Hc incrementos para cada entrada  
    DU = DMC*Er;
% Selección del 1er movimiento de manipuladas
    DUk = DU(1:nu,1);
% Renovación de la salida del controlador
    Uk = Ukm1 + DUk; 
    Ukm1 = Uk;
    
    sys = Uk;                 % vector de dimensión 2*nu 
%
  case {1, 2, 4, 9}                               % Unused flags
    sys = [];
    
  otherwise
    error(['unhandled flag = ',num2str(flag)]); % Error handling
end

 