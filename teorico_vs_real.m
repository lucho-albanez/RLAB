% =========================================================================
% SIMULACIÓN DINÁMICA: VIGA ARTICULADA CON MOTOR EXCÉNTRICO (1 GDL vs 2 GDL)
% =========================================================================
clear; clc; close all;

%% 1. PARÁMETROS DEL SISTEMA (Modificar aquí para iterar)
% Geometría y Masas de la Viga
L_v = 0.796;          % Longitud total de la viga [m]
m_v = 0.761;           % Masa de la viga [kg]
Jo = (1/3)*m_v*L_v^2; % Momento de inercia de la viga respecto a la articulación [kg*m^2]

% Distancias de montaje
L_k = L_v;          % Distancia desde la articulación al resorte principal [m]
L_m = 0.7;           % Distancia desde la articulación al motor/aislador [m]
L_varilla = 0.31;

% Masas del Motor y Aislador
m_motor     = 0.258 + 0.022 - 0.006;   % Masa pura del (motor [kg] + tornillos motor) + desbalance
m_iso_fija = 0.343;   % Masa de guías/soportes fijos a la viga [kg]
m_iso_movil = 0.073 ;   % Masa de placa/rodamientos que se mueven con el motor [kg]}
m_parasitas = 0.12;  %Masa para que el modelo teórico coincida con el lineal

% Masa total que oscila verticalmente en el aislador (2 GDL)
m_oscilante = m_motor + m_iso_movil;

% Rigideces
k   = 188.6;           % Rigidez del resorte principal (viga) [N/m]
k_a = 43;           % Rigidez del resorte del aislador [N/m]

% Parámetros de Excitación (Motor)
m_0   = 0.022 - 0.006;        % Masa excéntrica desbalanceada [kg]
e     = 0.045;        % Excentricidad (distancia al centro de rotación) [m]
f_hz  = 2.33;         % Frecuencia de giro del motor en [Hz] (Buscar resonancia)
w_mot = 2*pi*f_hz;   % Velocidad angular del motor [rad/s]

% Amortiguamiento
zeta_eq = 0.014;     % Relación de amortiguamiento crítico de la viga (1.4%)
zeta_a  = 0.014;     % Relación de amortiguamiento crítico del aislador (1.4%)

% Parámetros de Simulación
t_span = [0 60];     % Tiempo de simulación [segundos]

%% 2. SISTEMA DE 1 GDL (Viga Rígida sin Aislador)
% En este caso, el motor y toda la estructura del aislador son solidarios a la viga.
m_total_1gdl = m_motor + m_iso_fija + m_iso_movil + m_parasitas;

% Parámetros equivalentes
M_eq = Jo + m_total_1gdl * L_m^2;
K_eq = k * L_k^2;
C_eq = 2 * zeta_eq * sqrt(M_eq * K_eq);

% Cálculo e impresión de la frecuencia natural
wn_1gdl = sqrt(K_eq / M_eq);
wd_1gdl = wn_1gdl * sqrt(1-zeta_eq^2);
fn_1gdl = wn_1gdl / (2*pi);
fd_1gdl = wd_1gdl / (2*pi);
fprintf('--- SISTEMA DE 1 GDL ---\n');
fprintf('Frecuencia natural (wn): %.3f rad/s\n', wn_1gdl);
fprintf('Frecuencia natural (fn): %.3f Hz\n\n', fn_1gdl);
fprintf('Frecuencia amortiguada (wd): %.3f rad/s\n', wd_1gdl);
fprintf('Frecuencia amortiguada (fd): %.3f Hz\n\n', fd_1gdl);


% Resolución con ODE45 (Condiciones iniciales: theta=0, dtheta=0)
z0_1 = [0; 0]; 
[t1, z1] = ode45(@(t,z) eq_1gdl(t, z, M_eq, C_eq, K_eq, L_m, m_0, e, w_mot), t_span, z0_1);

% Extracción del desplazamiento angular (theta) y conversión a grados
theta_1gdl = z1(:,1) * (180/pi);

%% 3. SISTEMA DE 2 GDL (Con Aislador Activado)
% Cálculo de amortiguamiento físico del aislador
c_a = 2 * zeta_a * sqrt(m_oscilante * k_a);

% Armado de Matrices de Masa, Rigidez y Amortiguamiento
M_mat = [Jo + m_iso_fija * L_m^2, 0; 
         0,                       m_oscilante];

C_mat = [C_eq + c_a * L_m^2, -c_a * L_m; 
        -c_a * L_m,           c_a];

K_mat = [k * L_k^2 + k_a * L_m^2, -k_a * L_m; 
        -k_a * L_m,                k_a];

% Resolución con ODE45 (Condiciones iniciales: theta=0, y=0, dtheta=0, dy=0)
z0_2 = [0; 0; 0; 0];
[t2, z2] = ode45(@(t,z) eq_2gdl(t, z, M_mat, C_mat, K_mat, m_0, e, w_mot), t_span, z0_2);

% Extracción del desplazamiento angular (theta) y conversión a grados
theta_2gdl = z2(:,1) * (180/pi);
y_motor    = z2(:,2); % Desplazamiento vertical del motor

%% 4. GRAFICACIÓN DE RESULTADOS

%-----Ángulos

figure('Name', 'Comparación de Respuesta Dinámica', 'Color', 'w');
plot(t1, theta_1gdl, 'b', 'LineWidth', 1.5); hold on;
plot(t2, theta_2gdl, 'r', 'LineWidth', 1.5);
yline(10, 'k--', 'Límite Linealidad (+10°)');
yline(-10, 'k--', 'Límite Linealidad (-10°)');
grid on;
title('Respuesta Angular de la Viga: 1 GDL vs 2 GDL (Aislado)');
xlabel('Tiempo [s]');
ylabel('Ángulo \theta [Grados]');
legend('Sin Aislador (1 GDL)', 'Con Aislador (2 GDL)', 'Location', 'best');
xlim([0 t_span(end)]);

%-----Desplazamiento de la punta de la viga
% NOTA: Usamos los radianes (z1(:,1) y z2(:,1)) para calcular el arco, no los grados.
x_1gdl = z1(:,1) * L_v; 
x_2gdl = z2(:,1) * L_v;

figure('Name', 'Desplazamiento de la Punta de la Viga', 'Color', 'w');
plot(t1, x_1gdl, 'b', 'LineWidth', 1.5); hold on;
plot(t2, x_2gdl, 'r', 'LineWidth', 1.5);
grid on;
title('Respuesta de la Punta de la Viga: 1 GDL vs 2 GDL (Aislado)');
xlabel('Tiempo [s]');
ylabel('Desplazamiento Punta viga [m]');
legend('Sin Aislador (1 GDL)', 'Con Aislador (2 GDL)', 'Location', 'best');
xlim([0 t_span(end)]);

% 3. Cálculo de Amplitudes (MÉTODO ESTÁNDAR: RMS)
% MATLAB calcula el RMS de todos los puntos de la señal centrada.
rms1 = rms(x_1gdl);
rms2 = rms(x_2gdl);

% Para presentar el resultado en formato de Amplitud (metros)
% multiplicamos por la raíz de 2 (asumiendo régimen armónico)
amp1_m = rms1 * sqrt(2);
amp2_m = rms2 * sqrt(2);

%% 4. COMPARACIÓN: MODELO TEÓRICO VS MEDICIÓN EXPERIMENTAL
fprintf('\n--- ANÁLISIS DE ESTADO ESTACIONARIO (RMS) ---\n');

% 4.1 Cargar y procesar datos experimentales (CSVs)
opts = detectImportOptions('Lec_def_1_1GDL.csv');
opts.VariableTypes = {'double', 'double'}; 

data1_exp = rmmissing(readtable('Lec_def_1_1GDL.csv', opts));
t1_exp = (data1_exp.Tiempo_ms - data1_exp.Tiempo_ms(1)) / 1000;
% Centrar y pasar a metros
x1_exp = (data1_exp.Angulo_Grados - mean(data1_exp.Angulo_Grados)) * (pi/180) * L_v;

data2_exp = rmmissing(readtable('Lec_def_1_2GDL.csv', opts));
t2_exp = (data2_exp.Tiempo_ms - data2_exp.Tiempo_ms(1)) / 1000;
% Centrar y pasar a metros
x2_exp = (data2_exp.Angulo_Grados - mean(data2_exp.Angulo_Grados)) * (pi/180) * L_v;

% 4.2 Extraer Régimen Estacionario Teórico (Últimos 30 segundos)
tiempo_corte = 30; % Descartamos los primeros 30s de transitorio

idx_teo1 = find(t1 >= tiempo_corte);
t1_teo_est = t1(idx_teo1) - tiempo_corte; % Reiniciamos el cronómetro a 0
x1_teo_est = z1(idx_teo1, 1) * L_v;       % Desplazamiento en metros

idx_teo2 = find(t2 >= tiempo_corte);
t2_teo_est = t2(idx_teo2) - tiempo_corte;
x2_teo_est = z2(idx_teo2, 1) * L_v;

% 4.3 Cálculo Numérico (RMS convertido a Amplitud)
amp_teo_1 = rms(x1_teo_est) * sqrt(2);
amp_exp_1 = rms(x1_exp) * sqrt(2);

amp_teo_2 = rms(x2_teo_est) * sqrt(2);
amp_exp_2 = rms(x2_exp) * sqrt(2);

fact_reduct_teo = amp_teo_1/amp_teo_2;
fact_reduct_exp = amp_exp_1/amp_exp_2;

fprintf('Amplitud 1 GDL -> Teórica: %.2f mm | Experimental: %.2f mm\n', amp_teo_1*1000, amp_exp_1*1000);
fprintf('Amplitud 2 GDL -> Teórica: %.2f mm | Experimental: %.2f mm\n', amp_teo_2*1000, amp_exp_2*1000);
fprintf('Atenuación Teórica: %.1f%%\n', (1 - (amp_teo_2/amp_teo_1))*100);
fprintf('Factor de reducción teórico: %.2f\n', fact_reduct_teo)
fprintf('Factor de reducción experimental: %.2f\n', fact_reduct_exp)
fprintf('Atenuación Experimental: %.1f%%\n\n', (1 - (amp_exp_2/amp_exp_1))*100);

% 4.4 Graficación Comparativa
figure('Name', 'Validación del Modelo: 1 GDL y 2 GDL', 'Color', 'w', 'Position', [100, 100, 1000, 600]);

% Subplot 1: Sistema de 1 GDL
subplot(2,1,1);
plot(t1_teo_est, x1_teo_est*1000, 'k--', 'LineWidth', 1.5); hold on;
plot(t1_exp, x1_exp*1000, 'b', 'LineWidth', 1.2);
grid on;
title('Desplazamiento Punta Viga - 1 GDL (Resonancia a 2.32 Hz)');
ylabel('Desplazamiento (mm)');
legend('Teórico (ODE45)', 'Experimental (Acelerómetro)', 'Location', 'northeast');
xlim([0 10]); % Hacemos zoom a los primeros 10 segundos para ver bien la forma de onda
ylim([-max(abs(x1_exp*1000))*1.3, max(abs(x1_exp*1000))*1.3]);

% Subplot 2: Sistema de 2 GDL
subplot(2,1,2);
plot(t2_teo_est, x2_teo_est*1000, 'k--', 'LineWidth', 1.5); hold on;
plot(t2_exp, x2_exp*1000, 'r', 'LineWidth', 1.2);
grid on;
title('Desplazamiento Punta Viga - 2 GDL (Con Aislador Activado)');
xlabel('Tiempo en Estacionario (s)');
ylabel('Desplazamiento (mm)');
legend('Teórico (ODE45)', 'Experimental (Acelerómetro)', 'Location', 'northeast');
xlim([0 10]);
ylim([-max(abs(x1_exp*1000))*1.3, max(abs(x1_exp*1000))*1.3]); % Mantenemos la misma escala Y para ver la atenuación real

%-----Desplazamiento vertical del motor (Coordenada y, 2 GDL)
% figure('Name', 'Movimiento del Motor (2 GDL)', 'Color', 'w');
% plot(t2, y_motor, 'm', 'LineWidth', 1.5);
% grid on;
% title('Desplazamiento Vertical del Motor Aislado (y)');
% xlabel('Tiempo [s]');
% ylabel('Desplazamiento Motor y [m]');
% xlim([0 t_span(end)]);

% =========================================================================
% FUNCIONES LOCALES PARA ODE45
% =========================================================================

function dz = eq_1gdl(t, z, Meq, Ceq, Keq, Lm, m0, e, w)
    % z(1) = theta, z(2) = theta_punto
    dz = zeros(2,1);
    
    % Fuerza de excitación y momento resultante
    F_t = m0 * e * w^2 * sin(w * t);
    Momento_ext = F_t * Lm;
    
    % Ecuaciones de estado
    dz(1) = z(2);
    dz(2) = (Momento_ext - Ceq * z(2) - Keq * z(1)) / Meq;
end

function dz = eq_2gdl(t, z, M, C, K, m0, e, w)
    % z(1:2) = posiciones [theta; y]
    % z(3:4) = velocidades [theta_punto; y_punto]
    dz = zeros(4,1);
    
    % Vector de fuerza de excitación [Momento sobre viga; Fuerza sobre motor]
    F_t = m0 * e * w^2 * sin(w * t);
    F_vec = [0; F_t];
    
    % Ecuaciones de estado
    dz(1:2) = z(3:4);
    dz(3:4) = M \ (F_vec - C * z(3:4) - K * z(1:2)); 
    %La barra \ es para premultiplicar por la matriz inversa de M (de forma rápida y estable).
end