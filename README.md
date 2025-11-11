# Simulador LP-DMC para Calcinación de Yeso

**Control Predictivo con Optimización Económica para Proceso de Calcinación de Yeso**

## 📋 Descripción

Este proyecto implementa un sistema de control avanzado DMC (Dynamic Matrix Control) con una capa de optimización económica LP (Linear Programming) para un proceso de calcinación de yeso.

### Variables del Proceso

- **Y1:** Temperatura del producto (°C) - Objetivo: 145-160°C
- **Y2:** Temperatura de gases de salida (°C) - Objetivo: Minimizar
- **U:** Flujo de combustible (%) - Rango: 0-100%
- **D1, D2:** Perturbaciones del proceso

### Arquitectura de Control

```
Perturbaciones (D1, D2)
           ↓
    [Proceso Calcinador]
           ↓
      Predictor ← U(k-1)
           ↓
    [LP Optimizer] → Targets óptimos
           ↓
   [DMC Controller] → U(k)
           ↓
    [Proceso Calcinador]
```

## 🚀 Inicio Rápido

### Prerrequisitos

- MATLAB R2020a o superior
- Simulink
- Control System Toolbox
- Optimization Toolbox

### Instalación

1. Clonar el repositorio:
```bash
git clone https://github.com/bautialadio13/LP-DMC-ElectronicaIndustrial.git
cd LP-DMC-ElectronicaIndustrial
```

2. Abrir MATLAB y ejecutar:
```matlab
iniciar_simulacion
```

3. En el modelo Simulink que se abre, presionar **Run** ▶️

## 📁 Estructura del Proyecto

```
YesoSimu/
├── CalcinadoraYesoSimu.slx       # Modelo Simulink principal
├── ModeladoCalcinadoYeso.m       # Generación del modelo DMC
├── oploop_pred_5b.m              # S-function: Predictor
├── LP_module_3.m                 # S-function: Optimizador LP
├── dmc_ontroller_3.m             # S-function: Controlador DMC
├── modelo_2y1u1d.mat             # Matrices del modelo DMC
├── iniciar_simulacion.m          # Script de inicialización
├── configurar_LP_optimo.m        # Configuración óptima del LP
├── test_setpoint.m               # Guía de setpoints
├── MANUAL_USUARIO.txt            # Manual completo de usuario
└── README.md                     # Este archivo
```

## ⚙️ Configuración

### Parámetros del LP Optimizer

**Objetivo:** Mantener Y1 en 145-160°C y minimizar Y2

```matlab
Benefit for controlled variables:  [0; -100]
Cost for manipulated variables:    [5]
Operating limits for u:            [100; 0]
Operating limits for y:            [160; 400; 145; 0]
Operating limits for Du:           [10]
```

### Parámetros del DMC Controller

```matlab
weights on controlled variables:   [10; 1]
weights on manipulated variables:  [10]
Equal concern error for Dumax:     [5]
Ramp Rate:                         [1; 1]
Operating limits for y:            [400; 400; 0; 0]
```

### Parámetros del Predictor

```matlab
disturbances in open loop:  [0; 0]
```

## 🔧 Parámetros del Modelo DMC

- **Horizonte de predicción (Hp):** 200 pasos (600 s)
- **Horizonte de control (Hc):** 10 pasos (30 s)
- **Tiempo de muestreo (Ts):** 3 segundos
- **Número de muestras (N):** 515 (1545 s)
- **Retardos:** τ₁=7 pasos (21s), τ₂=44 pasos (132s)

## 📊 Resultados Esperados

### Comportamiento del Sistema

- **Y1 (Temp. Producto):** Se mantiene entre 145-160°C
- **Y2 (Temp. Gases):** Minimizada (eficiencia energética)
- **U (Combustible):** Ajustado automáticamente por el optimizador

### Rangos Operativos del Modelo

Con las ganancias actuales (K1=4.0, K2=2.5):

```
U = 50%  → Y1 ≈ 200°C, Y2 ≈ 125°C
U = 75%  → Y1 ≈ 300°C, Y2 ≈ 188°C
U = 100% → Y1 ≈ 400°C, Y2 ≈ 250°C
```

## 📖 Documentación

Para información detallada sobre:
- Descripción del sistema
- Configuración de parámetros
- Interpretación de resultados
- Experimentos de prueba
- Troubleshooting

Consultar: **[MANUAL_USUARIO.txt](MANUAL_USUARIO.txt)**

## 🧪 Experimentos de Prueba

### Experimento 1: Operación Nominal
```matlab
% LP: limit_y=[160;400;145;0], benCV_lp=[0;-100]
% Resultado: Y1~152°C, Y2 minimizado
```

### Experimento 2: Alta Prioridad en Eficiencia
```matlab
% LP: benCV_lp=[0;-500]
% Resultado: Y2 muy bajo, Y1 cerca de 145°C
```

### Experimento 3: Rango Amplio
```matlab
% LP: limit_y=[170;400;140;0]
% Resultado: Mayor flexibilidad, Y2 aún más bajo
```

## 🛠️ Scripts Auxiliares

### iniciar_simulacion.m
Inicializa workspace, carga modelo DMC y abre Simulink.
```matlab
iniciar_simulacion
```

### configurar_LP_optimo.m
Muestra la configuración óptima del optimizador LP.
```matlab
configurar_LP_optimo
```

### test_setpoint.m
Guía para configuración de setpoints.
```matlab
test_setpoint
```

## 🐛 Troubleshooting

### Error: "No feasible solution found"
- Verificar que `limit_y` tenga rangos alcanzables
- Reducir restricciones: aumentar límites de Y
- Aumentar `limit_Du` para mayor flexibilidad

### Y1 no se mantiene en rango
- Aumentar `weights_y` en DMC: `[10; 1]` o `[20; 1]`
- Verificar restricciones del LP: `limit_y=[160;400;145;0]`

### Oscilaciones
- Reducir `limit_Du`: `[5]` en vez de `[10]`
- Aumentar `weights_u` en DMC: `[15]` o `[20]`

### Humedad/Y2 negativa
- Verificar ganancias del modelo (K1=4.0, K2=2.5)
- Ajustar límites: `limit_y(4)=0` (mínimo de Y2)

## 📝 Historial de Cambios

### v1.0 (2025-11-11)
- ✅ Modelo DMC generado con ganancias realistas (K1=4.0, K2=2.5)
- ✅ LP configurado para optimización de temperatura de gases
- ✅ Sistema de manejo de errores en LP_module_3.m
- ✅ Scripts de inicialización y configuración
- ✅ Manual de usuario completo

## 👥 Autores

- **Bautista Aladio** - [bautialadio13](https://github.com/bautialadio13)

## 📄 Licencia

Este proyecto está bajo la Licencia MIT - ver el archivo LICENSE para detalles.

## 🙏 Agradecimientos

- Basado en el algoritmo DMC de Cutler & Ramaker (1979)
- Implementación de optimización económica LP según DMCplus
- Desarrollo para el curso de Electrónica Industrial

## 📧 Contacto

Para consultas o sugerencias:
- GitHub Issues: [Crear issue](https://github.com/bautialadio13/LP-DMC-ElectronicaIndustrial/issues)
- Email: [Contacto]

---

**⭐ Si este proyecto te fue útil, dale una estrella en GitHub!**
