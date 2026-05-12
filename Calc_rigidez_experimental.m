% Datos de entrada
long_inic = 63.7; % [mm]
masas = [1331; 1210; 765; 463; 396; 660; 606; 841; 909; 1028; 1105]; %[g]
longs_tot = [126.4; 119.9; 96.3; 81.3; 77.3; 91.1; 88.3; 100.8; 100.3; 110.2; 113.6]; %[mm]

if length(masas) ~= length(longs_tot)
    disp('Ingresá la misma cantidad de pesos que de longitudes')
    return
end

% Pasamos a metros y Newtons
def = (longs_tot - long_inic) * 10^(-3); 
pesos = masas * 9.81 * 10^(-3); 

% --- CÁLCULO MEDIANTE REGRESIÓN LINEAL ---
% polyfit ajusta una recta (grado 1) a los puntos (def, pesos)
% Devuelve un vector con [pendiente, ordenada_al_origen]
coeficientes = polyfit(def, pesos, 1); 

rigidez = coeficientes(1);            % La pendiente es "k"
tension_inicial = coeficientes(2);    % La ordenada es la fuerza inicial

% --- SALIDA POR CONSOLA ---
fprintf('\n--- RESULTADOS DEL RESORTE ---\n');
fprintf('Rigidez (k): %.1f N/m \n', rigidez);
fprintf('Tensión Inicial a vencer: %.2f N (aprox %.1f g)\n', tension_inicial, (tension_inicial/9.81)*1000);

% Opcional: Gráfica para visualizarlo
figure;
plot(def*1000, pesos, 'o', 'MarkerSize', 8, 'MarkerFaceColor', 'b'); hold on;
plot(def*1000, polyval(coeficientes, def), 'r-', 'LineWidth', 2);
xlabel('Deformación (mm)');
ylabel('Fuerza (N)');
title('Curva de calibración del resorte');
legend('Datos medidos', 'Ajuste Lineal', 'Location', 'northwest');
grid on;