---
inclusion: always
---

# Reglas globales del proyecto MRLM Saber 11

Fuente autoritativa: `AGENTS.MD` y `.kiro/specs/saber11-regresion/`. Este steering
replica las reglas que todo agente debe respetar siempre.

## Dos reglas duras

1. **Exogeneidad estricta (prohibición de sub-puntajes).** Ninguna variable
   explicativa puede provenir de los puntajes o desempeño de la prueba. Prohibidas
   como predictoras y como insumo de derivadas: `punt_matematicas`,
   `punt_lectura_critica`, `punt_c_naturales`, `punt_sociales_ciudadanas`,
   `punt_ingles`, `desemp_ingles`. `punt_global` es solo la respuesta `Y`.

2. **Cero alucinaciones en LaTeX.** El `.tex` solo cita cifras que existen en
   `outputs/resumenes/*.{txt,json}` o `outputs/tablas/**/*.{tex,csv}`. Nada de
   números escritos a mano o calculados dentro del documento.

## Separación análisis vs. exportación
- `R/01`–`R/04`: solo análisis estadístico (100–220 líneas); `source("R/utils_exportacion.R")`.
- Auxiliares de tema/PDF/PNG/booktabs/txt en `R/utils_exportacion.R`.
- Salidas únicamente en `outputs/{tablas,figuras}/cap01`…`cap04` (sin espejos `cap1/`/`cap2/`).

## Reglas de apoyo
- Reproducibilidad: `set.seed(2026)` y rutas relativas (`here::here()`), nunca
  `setwd()` con ruta absoluta.
- Muestra `n ∈ [3000, 4500]` (muestreo aleatorio estratificado reproducible).
- Todo código R incrustado en LaTeX va acompañado de explicación técnica e
  interpretación estadística.
- Idioma: español académico formal.

## Concurrencia
Ningún par de agentes edita la misma carpeta a la vez. Un capítulo LaTeX arranca solo
tras la verificación CLI de los `outputs/` del script R correspondiente.
