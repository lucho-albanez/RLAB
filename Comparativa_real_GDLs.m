clear; clc; close all;

% --- PARÁMETROS FÍSICOS ---
L_v = 0.796; % Longitud de la viga en metros

% 1. Cargar archivos
data1 = readtable('Lec_def_1_1GDL.csv');
data2 = readtable('Lec_def_1_2GDL.csv');

% 2. Procesamiento (Limpieza y Centrado)
t1 = (data1.Tiempo_ms - data1.Tiempo_ms(1)) / 1000;
theta1_deg = data1.Angulo_Grados - mean(data1.Angulo_Grados);

t2 = (data2.Tiempo_ms - data2.Tiempo_ms(1)) / 1000;
theta2_deg = data2.Angulo_Grados - mean(data2.Angulo_Grados);

% --- CONVERSIÓN A DESPLAZAMIENTO (METROS) ---
% Convertimos grados a radianes y multiplicamos por el radio (longitud de la viga)
x1_m = theta1_deg * (pi / 180) * L_v;
x2_m = theta2_deg * (pi / 180) * L_v;

% 3. Cálculo de Amplitudes (MÉTODO ESTÁNDAR: RMS)
% MATLAB calcula el RMS de todos los puntos de la señal centrada.
rms1 = rms(x1_m);
rms2 = rms(x2_m);

% Para presentar el resultado en formato de Amplitud (metros)
% multiplicamos por la raíz de 2 (asumiendo régimen armónico)
amp1_m = rms1 * sqrt(2);
amp2_m = rms2 * sqrt(2);

% 4. Cálculo del Cociente (Atenuación)
cociente = amp2_m / amp1_m;
reduccion_porcentual = (1 - cociente) * 100;

% Mostrar resultados en consola (pasamos a mm para mejor lectura)
fprintf('--- RESULTADOS DE DESPLAZAMIENTO EN LA PUNTA ---\n');
fprintf('Amplitud Máxima 1 GDL: %.2f mm\n', amp1_m * 1000);
fprintf('Amplitud Máxima 2 GDL: %.2f mm\n', amp2_m * 1000);
fprintf('Cociente (Amp2/Amp1): %.3f\n', cociente);
fprintf('Factor de reducción: %.3f\n', 1/cociente)
fprintf('Reducción de vibración: %.1f%%\n', reduccion_porcentual);

% 5. Graficación: Grados
figure('Name', 'Comparativa Angular (Grados)', 'Color', 'w');
plot(t1, theta1_deg, 'b', 'LineWidth', 1.2, 'DisplayName', '1 GDL (Original)');
hold on;
plot(t2, theta2_deg, 'r', 'LineWidth', 1.2, 'DisplayName', '2 GDL (Con Aislador)');
grid on;
title('Respuesta Angular en Resonancia (f = 2.32 Hz)');
xlabel('Tiempo (s)');
ylabel('Ángulo (Grados)');
legend('show');
ylim([-(max([max(abs(theta1_deg)), max(abs(theta2_deg))])*1.2), (max([max(abs(theta1_deg)), max(abs(theta2_deg))])*1.2)]);

% 6. Graficación: Metros
figure('Name', 'Comparativa Desplazamiento (Metros)', 'Color', 'w');
plot(t1, x1_m, 'b', 'LineWidth', 1.2, 'DisplayName', '1 GDL (Original)');
hold on;
plot(t2, x2_m, 'r', 'LineWidth', 1.2, 'DisplayName', '2 GDL (Con Aislador)');
grid on;
title('Desplazamiento Lineal en la Punta de la Viga');
xlabel('Tiempo (s)');
ylabel('Desplazamiento (m)');
legend('show');
ylim([-(max([max(abs(x1_m)), max(abs(x2_m))])*1.2), (max([max(abs(x1_m)), max(abs(x2_m))])*1.2)]);