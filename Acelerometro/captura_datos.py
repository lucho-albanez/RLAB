import serial
import csv
import time

# --- CONFIGURACIÓN ---
PUERTO = 'COM7'  
BAUD_RATE = 115200
ARCHIVO_CSV = 'Lec_def_4 _2GDL.csv' 
# ---------------------

# --- CONFIGURACIÓN DE TIEMPO ---
DURACION_ENSAYO = 60  # Segundos de grabación
# -------------------------------

try:
    ser = serial.Serial(PUERTO, BAUD_RATE)
    print(f"Conectado a {PUERTO}. Grabando ensayo de {DURACION_ENSAYO}s...")

    with open(ARCHIVO_CSV, mode='w', newline='') as file:
        writer = csv.writer(file)
        writer.writerow(['Tiempo_ms', 'Angulo_Grados'])

        # Sincronización de tiempo
        tiempo_inicio_captura = time.time() 

        while True:
            # Condición de parada automática
            if time.time() - tiempo_inicio_captura > DURACION_ENSAYO:
                print("Tiempo cumplido. Finalizando captura...")
                break 

            if ser.in_waiting > 0:
                try:
                    linea = ser.readline().decode('utf-8').strip()
                    datos = linea.split(',')
                    
                    # Validamos que sean 2 datos y que el primero sea numérico
                    if len(datos) == 2 and datos[0].isdigit():
                        writer.writerow(datos)
                        print(f"Grabando -> Tiempo: {datos[0]} ms | Ángulo: {datos[1]}°")

                except:
                    continue # Ignorar líneas mal formadas

except KeyboardInterrupt:
    print("\nGrabación detenida manualmente.")
except serial.SerialException as e:
    print(f"\nError de conexión: {e}")
finally:
    if 'ser' in locals() and ser.is_open:
        ser.close()
        print(f"Archivo '{ARCHIVO_CSV}' guardado correctamente.")