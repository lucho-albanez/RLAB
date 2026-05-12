#include <Arduino.h>
#include <Adafruit_MPU6050.h>
#include <Adafruit_Sensor.h>
#include <Wire.h>

Adafruit_MPU6050 mpu;

// Variables para el cálculo de tiempo
unsigned long tiempo_anterior = 0;

// Parámetros del Filtro Complementario
const float alpha = 0.96; // Peso del giroscopio (0.96 a 0.98 es ideal)
float angulo_filtrado = 0.0;
float offset_estatico = 0.0;

void setup() {
  Serial.begin(115200);
  while (!Serial) delay(10); // Esperar a que abra el puerto

  // Inicializar MPU6050
  if (!mpu.begin()) {
    Serial.println("Error: No se encontró el MPU6050");
    while (1) { delay(10); }
  }

  // Configurar rangos (para 5Hz y vibraciones, estos rangos andan muy bien)
  mpu.setAccelerometerRange(MPU6050_RANGE_16_G);
  mpu.setGyroRange(MPU6050_RANGE_2000_DEG);
  mpu.setFilterBandwidth(MPU6050_BAND_21_HZ); // Filtro pasabajos interno para atenuar ruido de alta frecuencia

  delay(100);

  // --- RUTINA DE CALIBRACIÓN ESTÁTICA ---
  // El motor debe estar apagado y la viga en reposo
  float suma_angulos = 0.0;
  const int NUM_MUESTRAS = 100;
  
  for (int i = 0; i < NUM_MUESTRAS; i++) {
    sensors_event_t a, g, temp;
    mpu.getEvent(&a, &g, &temp);
    
    // Calcular ángulo crudo del acelerómetro en grados (plano X-Z)
    float ang_acc = atan2(-a.acceleration.x, a.acceleration.z) * 180.0 / PI;
    suma_angulos += ang_acc;
    delay(10);
  }
  
  offset_estatico = suma_angulos / NUM_MUESTRAS;
  angulo_filtrado = offset_estatico; // Inicializar el filtro en la posición real
  
  tiempo_anterior = micros(); // Usamos micros() para mayor precisión en el dt
}

void loop() {
  sensors_event_t a, g, temp;
  mpu.getEvent(&a, &g, &temp);

  // 1. Calcular el dt (diferencia de tiempo en segundos)
  unsigned long tiempo_actual = micros();
  float dt = (tiempo_actual - tiempo_anterior) / 1000000.0;
  tiempo_anterior = tiempo_actual;

  // 2. Leer sensor
  // Velocidad angular en Y (convertida de rad/s a grados/s)
  float gyro_y_deg = g.gyro.y * 180.0 / PI; 
  
  // Ángulo según acelerómetro
  float angulo_acc = atan2(-a.acceleration.x, a.acceleration.z) * 180.0 / PI;

  // 3. Aplicar Filtro Complementario
  angulo_filtrado = alpha * (angulo_filtrado + gyro_y_deg * dt) + (1.0 - alpha) * angulo_acc;

  // 4. Restar la calibración inicial para tener oscilación neta respecto al "cero"
  float oscilacion_relativa = angulo_filtrado - offset_estatico;

  // 5. Enviar por puerto serial (formato: "Tiempo_ms,Angulo")
  // Usamos millis() para la estampa de tiempo que va al CSV
  Serial.printf("%lu,%.2f\n", millis(), oscilacion_relativa);

  // Pequeño delay para estabilizar la tasa de muestreo (aprox 100 Hz es suficiente para dinámica de 5Hz)
  delay(10); 
}