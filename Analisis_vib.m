% =========================================================================
% Análisis de Datos del MPU6050 (Viga Oscilatoria)
% =========================================================================
clear; clc; 
% close all;

% 1. Cargar los datos del CSV (Ignorando la basura inicial del ESP32)
filename = 'Vib_lib.csv';
opts = detectImportOptions(filename);
% Forzamos a que todo lo que lea sean números, si hay texto pone un NaN
opts.VariableTypes = {'double', 'double'}; 
data = readtable(filename, opts);

% Eliminar cualquier fila que tenga NaNs (la basura del inicio)
data = rmmissing(data);

% Extraer vectores
t = data.Tiempo_ms / 1000; 
theta = data.Angulo_Grados;

% Acondicionamiento ROBUSTO de la señal:
% 1. Quitamos la tendencia lineal/polinómica (la caída brusca a -50°)
theta_sin_deriva = detrend(theta);
% 2. Filtramos frecuencias bajísimas por debajo de 0.5 Hz (requiere Signal Processing Toolbox)
% Si no tenés el toolbox, la función detrend() sola ya debería hacer el milagro.
try
    theta_centrado = highpass(theta_sin_deriva, 0.5, 1/mean(diff(t)));
catch
    theta_centrado = theta_sin_deriva; % Fallback por si no hay toolbox
end

% 2. Cálculo de la Amplitud Máxima
% Usamos el valor absoluto máximo de la señal ya centrada
amplitud_max = max(abs(theta_centrado));

fprintf('--- RESULTADOS DEL ENSAYO ---\n');
fprintf('Amplitud Máxima detectada: %.2f grados\n', amplitud_max);

% 3. Cálculo de Frecuencia mediante FFT (Transformada de Fourier)
% Primero calculamos la frecuencia de muestreo promedio (Fs)
dt_promedio = mean(diff(t)); 
Fs = 1 / dt_promedio; 

L = length(theta_centrado); % Longitud de la señal
Y = fft(theta_centrado);    % Aplicar la FFT

% Calcular el espectro de magnitud (de dos lados a un lado)
P2 = abs(Y/L);
P1 = P2(1:floor(L/2)+1);
P1(2:end-1) = 2*P1(2:end-1);
f = Fs*(0:(L/2))/L; % Vector de frecuencias en Hz

% Encontrar el pico principal en el espectro de frecuencias (ignorando la f=0)
[magnitud_max, idx_pico] = max(P1);
frecuencia_dominante = f(idx_pico);

fprintf('Frecuencia de Oscilación Dominante: %.3f Hz\n', frecuencia_dominante);
fprintf('-----------------------------\n');

% 4. Graficar los resultados
figure('Name', 'Análisis Dinámico de la Viga', 'NumberTitle', 'off', 'Color', 'w');

% Gráfico 1: Dominio del Tiempo
subplot(2,1,1);
plot(t, theta_centrado, 'b', 'LineWidth', 1.5);
hold on;
% Líneas horizontales marcando la amplitud máxima
yline(amplitud_max, 'r--', 'LineWidth', 1);
yline(-amplitud_max, 'r--', 'LineWidth', 1);
hold off;
title('Ángulo de Oscilación vs Tiempo');
xlabel('Tiempo (s)');
ylabel('Ángulo (Grados)');
grid on;
axis tight;

% Gráfico 2: Dominio de la Frecuencia (Espectro)
subplot(2,1,2);
plot(f, P1, 'k', 'LineWidth', 1.5);
hold on;
% Marcar el pico de frecuencia con un punto rojo
plot(frecuencia_dominante, magnitud_max, 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'r');
hold off;
title('Espectro de Frecuencias (FFT)');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 10]); % Hacemos un "zoom" hasta 10 Hz (ya que tu motor da máx 5 Hz)
grid on;

% Agregar una etiqueta con el valor de la frecuencia en el gráfico
text(frecuencia_dominante + 0.2, magnitud_max, sprintf('%.2f Hz', frecuencia_dominante), ...
    'Color', 'r', 'FontWeight', 'bold');