// Definición de pines
const int stepPin = 9;
const int dirPin = 8;
const int potPin = A0;

// Variables para el control de tiempo del motor
unsigned long lastStepTime = 0;
unsigned long stepDelay = 0; // 0 significa motor detenido

// Variables para la lectura del potenciómetro
unsigned long lastPotReadTime = 0;
const int potReadInterval = 10; // Leer el potenciómetro cada 10 milisegundos

// Variables para la impresión por puerto serie
unsigned long lastPrintTime = 0;
const int printInterval = 250; // Imprimir datos cada 250 milisegundos

// Variables de cálculo
float smoothedPotValue = 0;
const float alpha = 0.1; // Factor de suavizado
float currentSpeed = 0.0; // Guardamos la velocidad actual de forma global para poder imprimirla

void setup() {
  pinMode(stepPin, OUTPUT);
  pinMode(dirPin, OUTPUT);
  digitalWrite(dirPin, HIGH);
  
  // Iniciamos la comunicación serie a alta velocidad
  Serial.begin(115200); 
  
  smoothedPotValue = analogRead(potPin); 
}

void loop() {
  unsigned long currentMicros = micros();
  unsigned long currentMillis = millis();

  // 1. Leer y suavizar el potenciómetro (cada 10 ms)
  if (currentMillis - lastPotReadTime >= potReadInterval) {
    lastPotReadTime = currentMillis;
    
    int rawPotValue = analogRead(potPin);
    smoothedPotValue = (alpha * rawPotValue) + ((1.0 - alpha) * smoothedPotValue);

    // 2. Mapear a VELOCIDAD
    if (smoothedPotValue > 15) { 
      float minSpeed = 200.0; 
      float maxSpeed = 3000.0; 
      
      currentSpeed = minSpeed + (smoothedPotValue / 1023.0) * (maxSpeed - minSpeed);
      stepDelay = 1000000.0 / currentSpeed; 
    } else {
      stepDelay = 0; 
      currentSpeed = 0.0; // Si está detenido, la velocidad es 0
    }
  }

// 3. Imprimir por el monitor serie (cada 250 ms)
  if (currentMillis - lastPrintTime >= printInterval) {
    lastPrintTime = currentMillis;
    
    // Ajusta esto según la configuración de los pines M0, M1 y M2 del DRV8825
    // Valores comunes: 1 (Full step), 2, 4, 8, 16 o 32
    int microstepping = 1; 
    
    // Un NEMA 17 estándar tiene 200 pasos físicos por vuelta
    float pasosPorVuelta = 200.0 * microstepping; 
    
    // Calculamos los giros por segundo
    float girosPorSegundo = currentSpeed / pasosPorVuelta;

    Serial.print("Potenciometro: ");
    Serial.print(smoothedPotValue, 0); // Lo dejamos sin decimales para que sea más legible
    Serial.print(" | Frecuencia real: ");
    Serial.print(girosPorSegundo, 2);  // Mostramos 2 decimales de precisión
    Serial.println(" giros/segundo");
  }

  // 4. Generar los pasos con alta precisión
  if (stepDelay > 0) { 
    if (currentMicros - lastStepTime >= stepDelay) {
      lastStepTime = currentMicros;
      
      digitalWrite(stepPin, HIGH);
      delayMicroseconds(2); 
      digitalWrite(stepPin, LOW);
    }
  }
}