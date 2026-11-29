---
inclusion: fileMatch
fileMatchPattern: 'R/**/*.R'
---

# Estándar de código R

## Reglas duras aplicables
- **Exogeneidad:** ninguna fórmula `lm()` puede tener a la derecha de `~` ninguna de
  `punt_matematicas`, `punt_lectura_critica`, `punt_c_naturales`,
  `punt_sociales_ciudadanas`, `punt_ingles`, `desemp_ingles`, ni derivadas de ellas.
  `punt_global` solo aparece como respuesta.
- **Reproducibilidad:** `set.seed(2026)` antes de cualquier operación aleatoria;
  rutas relativas con `here::here()`; prohibido `setwd()` absoluto.

## Convenciones
- Paquetes permitidos: `tidyverse`, `httr2`/`jsonlite`, `janitor`, `car`, `lmtest`,
  `nortest`, `tseries`, `mctest`, `margins`, `sandwich`, `modelsummary`,
  `kableExtra`, `patchwork`, `here`.
- Separación análisis/exportación: `R/01`–`R/04` (100–220 líneas) solo analizan;
  exportar vía `R/utils_exportacion.R`.
- Gráficos PDF+PNG y tablas booktabs solo en `outputs/{figuras,tablas}/cap01`…`cap04`
  (sin espejos `cap1/`/`cap2/`). Resúmenes en `outputs/resumenes/*.txt`.
- Antes de `shapiro.test()`, validar `length(res) <= 5000`.
