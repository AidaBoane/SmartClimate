#include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <ESPmDNS.h>
#include <WiFiManager.h> // Biblioteca tzapu/WiFiManager
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <DHT.h>
#include <math.h>

// Pinos do hardware
#define DHTPIN 4
#define DHTTYPE DHT11
#define RELAY_PIN 26

// Configurações do ecrã OLED SSD1306 
#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64
#define OLED_RESET -1
Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);

DHT dht(DHTPIN, DHTTYPE);
WebServer server(80);

// Configuração do Relé
const bool RELAY_ACTIVE_LOW = true;

// Variáveis de estado e controlo (geridas pela App Flutter)
String controlMode = "AUTO"; // "AUTO", "ON", "OFF"
float humOnThreshold = 65.0;  // Liga ventoinhas acima de 65%
float humOffThreshold = 60.0; // Desliga ventoinhas abaixo de 60% (histerese)

float currentTemp = NAN;
float currentHum = NAN;
double currentDewPoint = NAN;
bool relayState = false;

unsigned long lastRead = 0;
const unsigned long readInterval = 3000;

void setRelayState(bool turnOn) {
  relayState = turnOn;
  if (RELAY_ACTIVE_LOW) {
    digitalWrite(RELAY_PIN, turnOn ? HIGH : LOW);
  } else {
    digitalWrite(RELAY_PIN, turnOn ? LOW : HIGH);
  }
}

void sendCorsHeaders() {
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.sendHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
  server.sendHeader("Access-Control-Allow-Headers", "Content-Type");
}

// Endpoint GET /status -> envia JSON para a App Flutter
void handleStatus() {
  sendCorsHeaders();
  String json = "{";
  json += "\"device\":\"SmartClimate\",";
  json += "\"ip\":\"" + WiFi.localIP().toString() + "\",";
  json += "\"temperature\":" + (isnan(currentTemp) ? String("null") : String(currentTemp, 1)) + ",";
  json += "\"humidity\":" + (isnan(currentHum) ? String("null") : String(currentHum, 1)) + ",";
  json += "\"dew_point\":" + (isnan(currentDewPoint) ? String("null") : String(currentDewPoint, 1)) + ",";
  json += "\"relay\":" + String(relayState ? "true" : "false") + ",";
  json += "\"mode\":\"" + controlMode + "\",";
  json += "\"hum_on\":" + String(humOnThreshold, 1) + ",";
  json += "\"hum_off\":" + String(humOffThreshold, 1);
  json += "}";
  server.send(200, "application/json", json);
}

// Endpoint GET/POST /control?mode=AUTO&hum_on=65&hum_off=60
void handleControl() {
  sendCorsHeaders();

  if (server.hasArg("mode")) {
    String m = server.arg("mode");
    m.toUpperCase();
    if (m == "AUTO" || m == "ON" || m == "OFF") {
      controlMode = m;
    }
  }

  if (server.hasArg("hum_on")) {
    float val = server.arg("hum_on").toFloat();
    if (val >= 20.0 && val <= 95.0) {
      humOnThreshold = val;
      if (humOffThreshold >= humOnThreshold) {
        humOffThreshold = humOnThreshold - 3.0;
      }
    }
  }

  if (server.hasArg("hum_off")) {
    float val = server.arg("hum_off").toFloat();
    if (val >= 15.0 && val < humOnThreshold) {
      humOffThreshold = val;
    }
  }

  // Aplica imediatamente se estiver em modo manual
  if (controlMode == "ON") {
    setRelayState(true);
  } else if (controlMode == "OFF") {
    setRelayState(false);
  }

  handleStatus(); // Devolve o estado atualizado em JSON
}

void updateDisplay() {
  display.clearDisplay();
  display.setTextSize(1);
  display.setTextColor(SSD1306_WHITE);

  display.setCursor(0, 0);
  display.print("IP:");
  display.println(WiFi.localIP());
  display.drawLine(0, 10, 128, 10, SSD1306_WHITE);

  if (isnan(currentHum) || isnan(currentTemp)) {
    display.setCursor(0, 20);
    display.println("Erro leitura DHT11!");
    display.println("Rele: OFF (seguranca)");
    display.display();
    return;
  }

  display.setCursor(0, 15);
  display.print("Temp: ");
  display.print(currentTemp, 1);
  display.println(" C");

  display.setCursor(0, 26);
  display.print("Hum:  ");
  display.print(currentHum, 1);
  display.print("% (>");
  display.print(humOnThreshold, 0);
  display.println("%)");

  display.setCursor(0, 37);
  display.print("Orv:  ");
  display.print(currentDewPoint, 1);
  display.println(" C");

  display.setCursor(0, 50);
  display.print(controlMode);
  display.print(" | Vent: ");
  display.println(relayState ? "ON" : "OFF");

  display.display();
}

void setup() {
  Serial.begin(115200);
  delay(500);

  pinMode(RELAY_PIN, OUTPUT);
  setRelayState(false);
  dht.begin();

  if (!display.begin(SSD1306_SWITCHCAPVCC, 0x3C)) {
    Serial.println("ERRO: OLED SSD1306 nao encontrado.");
    while (true) delay(1000);
  }

  display.clearDisplay();
  display.setTextSize(1);
  display.setTextColor(SSD1306_WHITE);
  display.setCursor(0, 8);
  display.println("SmartClimate WiFi...");
  display.println("");
  display.println("Liga ao AP:");
  display.println("SmartClimate-Setup");
  display.display();

  // WiFiManager: abre portal cativo se nao tiver rede guardada
  WiFiManager wm;
  wm.setConfigPortalTimeout(180); // 3 minutos para configurar
  bool connected = wm.autoConnect("SmartClimate-Setup");

  if (!connected) {
    Serial.println("Falha ao ligar WiFi. A reiniciar...");
    delay(2000);
    ESP.restart();
  }

  Serial.print("WiFi ligado! IP: ");
  Serial.println(WiFi.localIP());

  if (MDNS.begin("smartclimate")) {
    Serial.println("mDNS ativo: http://smartclimate.local");
  }

  server.on("/status", HTTP_GET, handleStatus);
  server.on("/control", HTTP_GET, handleControl);
  server.on("/control", HTTP_POST, handleControl);
  server.onNotFound([]() {
    sendCorsHeaders();
    server.send(404, "application/json", "{\"error\":\"Rota nao encontrada\"}");
  });

  server.begin();
  Serial.println("Servidor API REST iniciado na porta 80.");
}

void loop() {
  server.handleClient();

  unsigned long now = millis();
  if (now - lastRead < readInterval) {
    return;
  }
  lastRead = now;

  currentHum = dht.readHumidity();
  currentTemp = dht.readTemperature();

  if (isnan(currentHum) || isnan(currentTemp)) {
    setRelayState(false);
    updateDisplay();
    return;
  }

  // Cálculo do Ponto de Orvalho (Magnus-Tetens)
  double gamma = (17.27 * currentTemp) / (237.7 + currentTemp) + log(currentHum / 100.0);
  currentDewPoint = (237.7 * gamma) / (17.27 - gamma);

  // Lógica de controlo
  if (controlMode == "AUTO") {
    if (!relayState && currentHum >= humOnThreshold) {
      setRelayState(true);
    } else if (relayState && currentHum <= humOffThreshold) {
      setRelayState(false);
    }
  } else if (controlMode == "ON") {
    setRelayState(true);
  } else {
    setRelayState(false);
  }

  updateDisplay();
}