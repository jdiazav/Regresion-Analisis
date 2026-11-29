# Regresión lineal múltiple — Resultados Saber 11 (Colombia)

Estudio estadístico que ajusta, valida y usa un **Modelo de Regresión Lineal
Múltiple (MRLM)** para explicar el puntaje global de la prueba Saber 11
(`punt_global`) a partir de variables **exógenas al examen** (condiciones
socioeconómicas del hogar, capital cultural familiar, características del
establecimiento y demografía del estudiante). Todo el análisis se desarrolla en R y
el informe científico se compila en LaTeX, con reproducibilidad total.

El proyecto está terminado: el pipeline de R, las salidas en `outputs/` y el informe
en `informe/` ya se generaron. Este documento describe cómo está construido y cómo
reproducirlo. (El plan de trabajo original que guio la ejecución quedó archivado como
referencia histórica; su contenido vive ahora en este README.)

## 1. Objetivo y alcance

Construir, validar y documentar un MRLM que explique `punt_global` usando solo
predictores exógenos a los exámenes, cumpliendo cuatro ejes:

1. **Análisis descriptivo:** diccionario de variables (definición, unidad, escala,
   fuente), hipótesis, visualizaciones y medidas de asociación.
2. **Ajuste del modelo:** selección iterativa y transparente, pruebas de hipótesis de
   los parámetros, transformaciones e interacciones, interpretación de coeficientes.
3. **Validación:** bondad de ajuste (R², R²_adj, σ̂, AIC, BIC) y análisis residual
   (linealidad, media cero, homocedasticidad, normalidad, incorrelación,
   multicolinealidad e influencia).
4. **Uso del modelo:** intervalos de confianza (respuesta media) e intervalos de
   predicción (nueva observación) para perfiles específicos.

Requisito transversal: el informe LaTeX incluye el código de R utilizado, siempre con
su explicación técnica y la interpretación estadística y sustantiva.

## 2. Reglas del proyecto

Dos reglas duras, detalladas en `AGENTS.MD`:

1. **Exogeneidad estricta.** Ninguna variable explicativa puede provenir de los
   puntajes o niveles de desempeño del examen (`punt_matematicas`,
   `punt_lectura_critica`, `punt_c_naturales`, `punt_sociales_ciudadanas`,
   `punt_ingles`, `desemp_ingles`). `punt_global` es solo la variable respuesta.
2. **Cero alucinaciones en LaTeX.** El informe solo cita cifras producidas por los
   scripts de R y guardadas en `outputs/`.

Reglas de apoyo: `set.seed(2026)` y rutas relativas (reproducibilidad); español
académico formal; todo bloque de código R del informe va acompañado de explicación e
interpretación.

## 3. Datos

- **Fuente:** dataset público `kgxf-xxbe` (Resultados únicos Saber 11, ICFES) del
  Portal Nacional de Datos Abiertos de Colombia.
- **API:** `https://www.datos.gov.co/resource/kgxf-xxbe.json` (Socrata/SODA).
- **Delimitación:** periodo `20224` (Saber 11 2022-2, Calendario A) con
  `estu_estadoinvestigacion = 'PUBLICAR'`.
- **Muestra:** de un universo limpio de 676.210 casos se extrae una muestra aleatoria
  estratificada reproducible de **4.000 estudiantes** (`set.seed(2026)`, estratos
  `cole_area_ubicacion × cole_naturaleza`). Este tamaño mantiene válidas las pruebas
  de diagnóstico clásicas (p. ej. Shapiro-Wilk exige n ≤ 5.000) y gráficos legibles.

### Variables

| Rol | Variable | Tipo | Notas |
| :-- | :-- | :-- | :-- |
| Respuesta | `punt_global` | Continua (0–500) | Única `Y` |
| Predictor | `fami_estratovivienda` | Ordinal (1–6, sin estrato) | Proxy de capacidad económica |
| Predictor | `cole_naturaleza` | Dicotómica | OFICIAL / NO OFICIAL |
| Predictor | `cole_area_ubicacion` | Dicotómica | URBANO / RURAL |
| Predictor | `cole_jornada` | Nominal | Categorías minoritarias reagrupadas |
| Predictor | `cole_bilingue` | Dicotómica | S / N |
| Predictor | `fami_educacionmadre` | Ordinal | Capital cultural (madre) |
| Predictor | `fami_educacionpadre` | Ordinal | Capital cultural (padre) |
| Predictor | `fami_tieneinternet` | Dicotómica | Acceso a internet |
| Predictor | `fami_tienecomputador` | Dicotómica | Tenencia de computador |
| Predictor | `fami_tieneautomovil` | Dicotómica | Proxy de ingreso |
| Predictor | `estu_genero` | Dicotómica | F / M |
| Derivada | `edad_anios` | Continua (años) | De `estu_fechanacimiento`; depura 14–30 |
| Derivada | `indice_hacinamiento` | Continua | `fami_personashogar / fami_cuartoshogar` |
| Derivada | `indice_activos` | Discreta (0–4) | Suma de activos del hogar (opcional) |

**Prohibidas como predictoras:** `punt_matematicas`, `punt_lectura_critica`,
`punt_c_naturales`, `punt_sociales_ciudadanas`, `punt_ingles`, `desemp_ingles`.

## 4. Estructura del repositorio

```text
R/                 Un script por etapa (fuente de todo el análisis)
  00_descarga_y_limpieza.R   Ingesta, limpieza, variables derivadas y muestreo
  01_analisis_descriptivo.R  Cap. 1: descriptivos, hipótesis y asociaciones
  02_ajuste_modelo.R         Cap. 2: selección del modelo, interacciones, t y F
  03_validacion_modelo.R     Cap. 3: bondad de ajuste, residuales y supuestos
  04_uso_modelo.R            Cap. 4: perfiles, IC (media) e IP (predicción)
  utils_exportacion.R        Utilidades compartidas de exportación
data/
  raw/           Descarga cruda (no versionada; ~200 MB)
  processed/     saber11_limpio.rds (no versionado; regenerable)
outputs/         Contrato R -> LaTeX (fuente única de cifras del informe)
  figuras/       Gráficas por capítulo (.pdf + .png)
  tablas/        Tablas por capítulo (.tex + .csv)
  resumenes/     Resúmenes de resultados por capítulo
  modelos/       Objetos lm() (no versionados; regenerables)
informe/         Documento LaTeX (main.tex + secciones/)
.kiro/           Spec (requirements, design, tasks) y steering del proyecto
.cursor/rules/   Reglas equivalentes para Cursor
```

El directorio `outputs/` es el **contrato único** entre el análisis y el informe: los
scripts de R escriben allí todas las figuras, tablas y cifras, y el LaTeX solo las
lee. Ninguna cifra del informe se escribe a mano.

## 5. Metodología por capítulo

- **Cap. 1 — Descriptivo** (`R/01`): auditoría de limpieza, estadísticas univariadas,
  ≥5 hipótesis sustantivas, gráficas (histograma/densidad, boxplots, dispersión con
  suavizado, interacciones) y asociaciones (Pearson/Spearman, η² vía ANOVA, pruebas
  t/Wilcoxon, V de Cramér).
- **Cap. 2 — Ajuste** (`R/02`): construcción secuencial (base aditivo → términos
  no lineales como `I(edad^2)` → interacciones socioeducativas → selección por
  `step()` con AIC/BIC y pruebas F parciales), inferencia sobre los parámetros (ANOVA
  global, pruebas t, `confint` al 95%) y efectos marginales cuando aplica.
- **Cap. 3 — Validación** (`R/03`): bondad de ajuste y análisis residual completo —
  linealidad, media cero (`t.test`), homocedasticidad (Breusch-Pagan, Bartlett,
  Levene; robustos HC3 como sensibilidad), normalidad (histograma, QQ y las cuatro
  pruebas formales), incorrelación (Durbin-Watson), multicolinealidad (VIF/GVIF,
  `mctest`) e influencia (leverage, residuales estudentizados, distancia de Cook).
- **Cap. 4 — Uso** (`R/04`): perfiles de estudiante dentro del rango observado,
  estimación puntual, IC (respuesta media) e IP (observación individual) al 95%, con
  gráfico comparativo de intervalos.

## 6. Requisitos

- R (probado con 4.6.2) con los paquetes: `dplyr`, `tidyr`, `tibble`, `stringr`,
  `purrr`, `ggplot2`, `knitr`, `broom`, `car`, `margins`, `lmtest`, `sandwich`,
  `nortest` y, opcionalmente, `mctest`.
- Una distribución LaTeX con `latexmk` y `pdflatex` (TeX Live o MiKTeX); paquetes
  usados por el informe: `tabularx`, `listings`, `booktabs`, `subcaption`, `babel`
  (español).

## 7. Reproducción

```bash
make r_all    # ejecuta R/00 .. R/04 en orden y regenera outputs/
make pdf       # compila informe/main.tex -> informe/main.pdf
make verify    # comprueba resúmenes por capítulo y warnings críticos de LaTeX
make all       # r_all + pdf + verify
```

`R/00_descarga_y_limpieza.R` reutiliza `data/raw/` si ya existe la descarga; si no,
la obtiene de la API de Datos Abiertos. La muestra es reproducible, de modo que el
pipeline reconstruye los mismos resultados desde cero.

## 8. Arquitectura de desarrollo (histórico)

El proyecto se desarrolló con un flujo multi-agente coordinado: Kiro como arquitecto
y QA (Spec, steering y auditoría de la rúbrica), un agente de R para el análisis y un
agente de LaTeX para la redacción, con ejecución y compilación por CLI. La separación
de responsabilidades quedó fijada en `.kiro/specs/saber11-regresion/` (requisitos,
diseño y tareas) y replicada en `.cursor/rules/` para Cursor. Esa coordinación ya
cumplió su función; se documenta aquí solo como contexto.
