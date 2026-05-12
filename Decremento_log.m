% =========================================================================
% CÁLCULO DE AMORTIGUAMIENTO POR DECREMENTO LOGARÍTMICO
% =========================================================================
% clear; clc; close all;

% 1. Cargar y limpiar datos (A prueba de basura serial)
filename = 'Vib_lib3.csv';
opts = detectImportOptions(filename);
opts.VariableTypes = {'double', 'double'}; 
data = readtable(filename, opts);
data = rmmissing(data);

t = data.Tiempo_ms / 1000; 
theta = data.Angulo_Grados;

% 2. Centrar la señal usando el reposo final
% Asumimos que en las últimas 100 muestras la viga ya dejó de oscilar
offset = mean(theta(end-100:end)); 
theta_centrado = theta - offset;

% 3. AUTO-RECORTE (Eliminamos el tiempo muerto del inicio)
[~, idx_soltar] = max(abs(theta_centrado)); % Busca el desplazamiento máximo (cuando la tenías con la mano)
t_libre = t(idx_soltar:end) - t(idx_soltar); % Empezamos el cronómetro en 0
theta_libre = theta_centrado(idx_soltar:end);

% Invertimos la señal si la soltaste hacia abajo (para que empiece en positivo)
if theta_libre(1) < 0
    theta_libre = -theta_libre;
end

% 4. Detección de picos y valles (Método Peak-to-Peak)
min_muestras_pico = 30; 
[picos_pos, locs_pos] = findpeaks(theta_libre, 'MinPeakDistance', min_muestras_pico);

% Para encontrar los valles, invertimos la señal y buscamos picos
[picos_neg_inv, locs_neg] = findpeaks(-theta_libre, 'MinPeakDistance', min_muestras_pico);
picos_neg = -picos_neg_inv;

% 5. Cálculo del Decremento Logarítmico (Inmune a la deriva del sensor)
% Nos aseguramos de tener la misma cantidad de picos y valles emparejados
n_ciclos = min(10, min(length(picos_pos), length(picos_neg)) - 1); 

% Calculamos la amplitud real (mitad de la distancia pico a pico) para el inicio y el fin
amp_0 = (picos_pos(1) - picos_neg(1)) / 2;
amp_n = (picos_pos(1 + n_ciclos) - picos_neg(1 + n_ciclos)) / 2;

% Ecuaciones fundamentales
delta = (1 / n_ciclos) * log(amp_0 / amp_n);
zeta_medido = delta / sqrt(4*pi^2 + delta^2);

% 6. Reporte en consola
fprintf('--- RESULTADOS CORREGIDOS (PEAK-TO-PEAK) ---\n');
fprintf('Amplitud inicial real (Amp_0): %.2f°\n', amp_0);
fprintf('Amplitud ciclo %d (Amp_n): %.2f°\n', n_ciclos, amp_n);
fprintf('Decremento Logarítmico (delta): %.4f\n', delta);
fprintf('Coeficiente de Amortiguamiento (Zeta): %.5f (%.2f%%)\n', zeta_medido, zeta_medido*100);
fprintf('------------------------------------------\n');

% 7. Graficación de comprobación
figure('Name', 'Vibración Libre (Corrección Pico a Pico)', 'Color', 'w');
plot(t_libre, theta_libre, 'b', 'LineWidth', 1); hold on;

% Marcar picos superiores e inferiores
plot(t_libre(locs_pos(1:n_ciclos+1)), picos_pos(1:n_ciclos+1), 'ro', 'MarkerFaceColor', 'r', 'MarkerSize', 5);
plot(t_libre(locs_neg(1:n_ciclos+1)), picos_neg(1:n_ciclos+1), 'go', 'MarkerFaceColor', 'g', 'MarkerSize', 5);

% Trazar la línea media que demuestra el corrimiento del sensor
linea_media = (picos_pos(1:n_ciclos+1) + picos_neg(1:n_ciclos+1)) / 2;
plot(t_libre(locs_pos(1:n_ciclos+1)), linea_media, 'k--', 'LineWidth', 1.5);

title(sprintf('Amortiguamiento Estructural | \\zeta real: %.3f%%', zeta_medido*100));
xlabel('Tiempo desde liberación (s)');
ylabel('Ángulo (Grados)');
grid on;
xlim([0 t_libre(locs_pos(n_ciclos+1)) + 1]);
legend('Señal Cruda', 'Picos Superiores', 'Valles (Picos Inferiores)', 'Deriva del Filtro (Offset DC)');