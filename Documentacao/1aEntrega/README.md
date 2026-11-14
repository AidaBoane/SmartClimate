# Projeto: SmartClimate - Monitor de Conforto Térmico e Risco de Condensação

## Identificação

- **Universidade:** Universidade Europeia
- **Faculdade:** Faculdade de Design, Tecnologia e Comunicação
- **Curso:** Engenharia Informática On-line (5.º Semestre)
- **Estudante:** Aida Boane (20141956)
- **Unidades Curriculares:** Sistemas Distribuídos, Computação Física e IoT, Inteligência Artificial, Engenharia de Software
- **Repositório GitHub:** https://github.com/AidaBoane/SmartClimate.git

---

## 1. Descrição Completa do Objetivo do Projeto
Durante os meses de inverno, as habitações enfrentam frequentemente níveis elevados de humidade interior e variações térmicas bruscas. Este fenómeno propicia o aparecimento de condensação nas paredes e caixilharias, promovendo o desenvolvimento de fungos e prejudicando o conforto e a saúde dos residentes.

**Objetivos do Projeto:**
- Desenvolver um dispositivo inteligente baseado em ESP32 para monitorizar em tempo real a temperatura, a humidade relativa e a luminosidade de uma divisão.
- **Integrar um sistema de controlo ativo em malha fechada (*closed-loop control*) com duas ventoinhas de 120 mm (Tacens Anima AF12)** acionadas por um módulo relé e alimentadas por uma fonte de 12V 2A dedicada, permitindo a extração automatizada de ar húmido e a renovação climática.
- Persistir os dados recolhidos numa base de dados MySQL através de uma arquitetura de comunicação REST.
- Desenvolver um modelo de Inteligência Artificial capaz de cruzar os dados internos recolhidos com previsões meteorológicas externas para antecipar o risco de formação de condensação e automatizar a atuação eletromecânica.
- Disponibilizar uma interface e alertas automatizados para mitigar problemas de microclima interior de forma preventiva.

## 2. Público-Alvo
Habitantes de residências, inquilinos e proprietários que pretendem monitorizar o microclima interior e prevenir problemas de humidade, condensação e desconforto térmico de forma automatizada, preventiva e energeticamente eficiente.

## 3. Levantamento de Hardware e Software Necessários
Para a implementação bem-sucedida da solução, foram selecionados os seguintes recursos:

- **Hardware:**
  - **Microcontrolador ESP32:** Unidade central com Wi-Fi e Bluetooth integrados para processamento e comunicação.
  - **Sensor DHT22:** Sensor de alta precisão para medição da temperatura e humidade relativa do ar.
  - **Sensor LDR (Light Dependent Resistor):** Para monitorização da luminosidade ambiente.
  - **Display OLED I2C (SSD1306):** Para exibição local de métricas, risco de condensação e alertas em tempo real.
  - **Módulo Relé (1 ou 2 Canais):** Interface de comutação com isolamento por optoacoplador para separar a lógica de 3.3V da potência.
  - **Atuadores de Ventilação:** 2x Ventoinhas de 120 mm (Tacens Anima AF12) para insuflação e extração de ar.
  - **Fonte de Alimentação 12V 2A (24W):** Transformador AC/DC externo com adaptador de terminais em parafuso para alimentar as ventoinhas em segurança.
  - **Estrutura Física / Maquete:** Estrutura em madeira para suporte físico e fixação mecânica das ventoinhas e componentes.
  - **Breadboard e Cabos Jumpers:** Para a montagem elétrica e de prototipagem.

- **Software:**
  - **Firmware:** VS Code com a extensão PlatformIO (desenvolvimento em C++).
  - **Backend e API:** Servidor REST para receção e tratamento de dados, bem como envio de comandos bidirecionais.
  - **Base de Dados:** MySQL para o armazenamento relacional e histórico dos dados ambientais e estados dos atuadores.
  - **Inteligência Artificial:** Python para execução do modelo preditivo de ponto de orvalho e consumo de API meteorológica externa.
  - **Controlo de Versões:** Git e GitHub para gestão do código-fonte e documentação.

## 4. Desenho da Infraestrutura Computacional
A infraestrutura do sistema adota uma arquitetura distribuída em camadas, estruturada da seguinte forma:

1. **Camada de Dispositivo (Edge / IoT & Atuação):**
   - O microcontrolador ESP32 lê os dados do sensor DHT22 e LDR, calcula localmente o ponto de orvalho, apresenta feedback imediato no display OLED e comuta o relé para acionar as ventoinhas de 120 mm quando os limiares críticos de humidade são excedidos.
2. **Camada de Comunicação e Rede:**
   - Através da rede Wi-Fi doméstica, o ESP32 envia periodicamente os dados ambientais e recebe comandos remotos utilizando pedidos HTTP (API REST).
3. **Camada de Servidor e Persistência (Backend):**
   - O servidor processa os pedidos recebidos e armazena os registos de forma estruturada numa base de dados **MySQL**.
4. **Camada de Inteligência Artificial e Processamento Externo:**
   - Um módulo em Python consome uma API meteorológica externa para obter dados climáticos exteriores, cruza-os com o histórico e executa o cálculo preditivo do ponto de orvalho, gerando alertas preventivos e recomendações de ventilação.

*(Esquema textual da infraestrutura)*  
`[Sensor DHT22 / ESP32]` --(Wi-Fi / REST API)--> `[Servidor Backend / MySQL]` <--- `[Modelo de IA / Python & API Externa]`  
`[ESP32 GPIO]` ---> `[Módulo Relé]` ---> `[Fonte 12V 2A]` ---> `[2x Ventoinhas 120mm]`

## 5. Esboço do Artefacto Físico e Diagrama de Circuitos
O protótipo físico será montado integrando a eletrónica na breadboard e fixando os atuadores numa estrutura de madeira, seguindo o seguinte planeamento de ligações:
- **Alimentação Lógica:** O ESP32 fornece 3.3V e GND para alimentar o sensor DHT22 e o display OLED.
- **Alimentação de Potência:** Fonte externa de 12V 2A ligada através do adaptador de terminais ao módulo relé para alimentar as duas ventoinhas de 120 mm em paralelo, garantindo isolamento galvânico face à lógica de 3.3V.
- **Sensor DHT22:** Ligado ao pino digital GPIO 4 do ESP32 para transmissão de dados de temperatura e humidade.
- **Display OLED I2C:** Ligado aos pinos SDA (GPIO 21) e SCL (GPIO 22).
- **Sensor LDR:** Integrado num divisor de tensão ligado a uma porta analógica (ADC) do ESP32.
- **Módulo Relé:** Acionado por um pino digital de saída do ESP32 para controlo automático ou manual das ventoinhas.

## 6. Lista Preliminar de Material Necessário
- 1x Placa de Desenvolvimento ESP32 (DevKit V1 / NodeMCU com USB-C)
- 1x Sensor de Temperatura e Humidade DHT22
- 1x Display OLED I2C 0.96" (SSD1306)
- 1x Sensor LDR + Resistência de 10kΩ
- 1x Módulo Relé 5V (1 ou 2 Canais) com optoacoplador
- 2x Ventoinhas PC 120 mm (Tacens Anima AF12)
- 1x Fonte de Alimentação / Transformador 12V 2A (24W) com adaptador DC de terminais
- 1x Caixa / Placa estrutural em madeira para maquete
- 1x Breadboard (Placa de ensaio)
- Cabos Jumpers (Macho-Macho, Macho-Fêmea) e Fios de ligação
- 1x Cabo USB para programação e alimentação lógica

## 7. Plano de Trabalho e Metodologia (Engenharia de Software)
O desenvolvimento do projeto decorrerá de forma individual, abrangendo todo o ciclo de vida do software e hardware através das seguintes etapas:

1. **Ideação e Investigação do Problema:**
   - Identificação da necessidade de monitorização de condensação em habitações, definindo a transição de um sistema passivo para um sistema ativo de controlo em malha fechada.
2. **Seleção Tecnológica e Levantamento de Requisitos:**
   - Escolha do kit de hardware (ESP32, DHT22, relé, ventoinhas de 120mm e fonte 12V) e definição formal dos requisitos funcionais e não funcionais do sistema.
3. **Desenho da Arquitetura e Infraestrutura:**
   - Modelação da comunicação distribuída, desenho do esquema computacional, isolamento de potências e planeamento da base de dados relacional.
4. **Esboço e Simulação do Hardware:**
   - Planeamento físico da montagem dos componentes na breadboard e construção estrutural da maquete em madeira.
5. **Codificação e Desenvolvimento (Implementação):**
   - Programação do firmware no PlatformIO para leitura dos sensores, lógica de acionamento do relé e envio via REST.
   - Desenvolvimento do backend, ligação à base de dados MySQL e implementação do modelo preditivo em Python.
6. **Testes e Validação:**
   - Execução de testes unitários e de integração para validar a cadeia completa de recolha de dados, persistência, atuação eletromecânica das ventoinhas e emissão de alertas.
7. **Implantação e Entrega Final:**
   - Montagem final do protótipo físico, compilação da documentação final, produção do vídeo demonstrativo e poster académico.