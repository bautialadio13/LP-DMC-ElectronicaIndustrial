function [sys,x0,str,ts] = oploop_pred_5b(t,x,u,flag,file_model,dato_rf)

% OPEN LOOP PREDICTION PROFILE from 1 to Hp.
%
% An M-file S-function for computing the open-loop predictions from past
% manipulated changes and past measured disturbance changes. This routine
% accountS for the residual dynamics existing beyond the convolution
% truncation-time due to early truncation and/or integral modes.
%

global  ny nu nd Ts N Irs...    % parameters
        M  A  Ad    % matrices
    
persistent ukm2 dkm2 Rf K Ykm1lkm1 Nm ...
            

switch flag,
    
  case 0                       
%% INITIALIZATION
      
    load(file_model)           % loads ny nu nd Ts N Irs M A Ad  

% Call simsizes for a sizes structure, fill it in, and convert it 
% to a sizes array.

    sizes = simsizes;
    sizes.NumContStates  = 0;
    sizes.NumDiscStates  = 0;
    sizes.NumOutputs     = N*ny;   % trayectoria (o perfil) entero (desde k hasta k+N-1) + error de prediccion(k): (N-1)*ny+ny 
    sizes.NumInputs      = nd+ny+nu;   % la información feedback y los últimos DU        
    sizes.DirFeedthrough = 1;            % Matrix D is empty.
    sizes.NumSampleTimes = 1;

    sys = simsizes(sizes);
    x0  = [];          % Initialize the discrete states.
    str = [];          % Set str to an empty matrix.
    ts  = [Ts 0];      % sample time: [period, offset]
   
    dkm2 = zeros(nd,1);   % disturbance at time k-2 needed below
    ukm2 = zeros(nu,1);     % input at time k-2 needed below   
    Ykm1lkm1 = zeros(N*ny,1); %mejor si cargo un yk conocido e todo el perfil 
    
    Rf = zeros(ny,ny);         % prepara la matriz de factores de rotación.
    for i=1:length(Irs),
      Rf(Irs(i),Irs(i)) = dato_rf(i);  %(i)  $$$$$
    end
        
    Iny = eye(ny);
    K = [];
    for j=0:N-2,
        Kaux = Iny + j*Rf;
        K = [K; Kaux];
    end
    K = [K; Rf]; %(N*ny x ny) ganacia del filtro de kalman
    
    Nm = zeros(ny,N*ny); Nm(1:ny,1:ny)=Iny;

  case 3               
%% Prediction vector: THE OPEN LOOP TRAJECTORIES, from k to k+N-2 

% Read the inputs to the predictor   (vectores columna)
    dkm1 = u(1:nd,1);                   % measured disturbances at time k, d(k-1)
    yk = u(nd+1:nd+ny,1);              % feedback information from the process, y(k)
    ukm1 = u(nd+ny+1:nd+ny+nu,1);     % last control value applied, u(k-1)  
    
    Dukm1 = ukm1-ukm2;                % last control increment applied, Du(k-1)
    ukm2 = ukm1;
                        
% Update Dd(k-1) aplied, DD (disturbance)
    Ddkm1 = dkm1 - dkm2;
    dkm2 = dkm1;

    Yklk = M*Ykm1lkm1 + A*Dukm1 + Ad*Ddkm1 + K*(yk - Nm*(M*Ykm1lkm1 + A*Dukm1 + Ad*Ddkm1));
    Ykm1lkm1 = Yklk;
% Error de predicción(k) para sintonizar Rf: 
    ek = (yk - Nm*(M*Ykm1lkm1 + A*Dukm1 + Ad*Ddkm1)); %(ny x 1)
% ROUTINE OUTPUT
    sys = [Yklk(1:(N-1)*ny,1); ek];    % column vector of dimension (N-1)*ny / el estado x(k|k) no es salida 
    
  case {1, 2, 4, 9}                         % Unused flags
    sys = [];
    
  otherwise
    error(['unhandled flag = ',num2str(flag)]); % Error handling
end


% cosas que no funcionan
%     yk = u(nd+1:nd+ny,1);  %vec columna  %NO funciona en INICIALIZACION!!
%     Ykm1lkm1 = [];
%     for i=1:(N-1),
%         Ykm1lkm1 = [Ykm1lkm1; yk ];
%     end
%     Ykm1lkm1 = [Ykm1lkm1; zeros(ny,1) ]; %estados (para modelar dinamica
%     residual) inicializados en zero
