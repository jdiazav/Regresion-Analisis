# Plan de Trabajo Multi-Agente: Modelo de Regresión Lineal Múltiple sobre Resultados Saber 11 (Colombia)

Este documento establece la arquitectura operativa, metodológica y técnica para coordinar múltiples agentes de Inteligencia Artificial (**Kiro**, **Cursor** y **OpenCode**) en el desarrollo de un estudio estadístico completo en **R** y su informe científico compilado en **LaTeX**, utilizando los microdatos públicos de las pruebas **Saber 11** del ICFES disponibles en el Portal Nacional de Datos Abiertos de Colombia.

---

## 1. Objetivo y Alcance Académico

Construir, validar y documentar un **Modelo de Regresión Lineal Múltiple (MRLM)** que explique el puntaje global de los estudiantes en la prueba Saber 11 ($Y = \texttt{punt\_global}$) a partir de **variables explicativas estrictamente exógenas a los exámenes** (condiciones socioeconómicas del hogar, capital cultural familiar, características del establecimiento educativo y demografía del estudiante), garantizando reproducibilidad total y el cumplimiento riguroso de los cuatro ejes exigidos:

1. **Análisis descriptivo de los datos:** diccionario completo (definición, unidad de medición, escala, fuente), formulación de hipótesis, visualizaciones y medidas de asociación.
2. **Ajuste del modelo:** proceso iterativo y transparente de selección del modelo, pruebas de hipótesis de los parámetros, evaluación de transformaciones e interacciones, e interpretación no trivial de los coeficientes.
3. **Validación del modelo:** medidas de bondad de ajuste ($R^2$, $R^2_{\text{adj}}$, $\hat{\sigma}$, AIC, BIC) y análisis residual exhaustivo (omisión de variables, media cero, homocedasticidad, normalidad, incorrelación, multicolinealidad e influencia).
4. **Uso del modelo:** cálculo e interpretación comparativa de intervalos de confianza (respuesta media) e intervalos de predicción (nueva observación) para perfiles específicos de las variables explicativas.
5. **Requisito transversal obligatorio:** el documento final en LaTeX debe incluir **todos los códigos de R utilizados**, acompañados siempre de la explicación técnica del procedimiento y la interpretación estadística y sustantiva de los resultados.

---

## 2. Arquitectura Multi-Agente y Recomendaciones de Herramientas

Dado que cuentas con acceso a **Kiro**, **Cursor** y **OpenCode**, la estrategia óptima no es usarlos de forma redundante, sino asignar a cada herramienta el rol donde su arquitectura destaca, evitando conflictos de edición simultánea sobre los mismos archivos.

### 2.1 Matriz de Asignación de Roles

| Agente / Rol | Herramienta Recomendada | Responsabilidad Principal | Carpetas con Permiso de Escritura |
| :--- | :--- | :--- | :--- |
| **Agente 0: Arquitecto y QA (Orquestador)** | **Kiro** (Modo *Specs* + *Steering* + *Hooks*) | Definir especificaciones (`requirements.md`, `design.md`, `tasks.md`), establecer reglas globales del proyecto, validar contratos de datos y auditar el cumplimiento de la rúbrica. | `.kiro/`, `AGENTS.md`, `docs/` |
| **Agente 1: Científico de Datos (R)** | **Cursor** (Modo *Agent/Composer* + `.cursor/rules`) | Descarga/filtrado desde Datos Abiertos, limpieza, análisis exploratorio, ajuste iterativo del MRLM, pruebas estadísticas, generación de gráficas vectoriales y exportación de tablas/resúmenes estructurados. | `R/`, `data/`, `outputs/` |
| **Agente 2: Redactor Científico (LaTeX)** | **Cursor** (sesión dedicada) o **Kiro** (por tareas de Spec) | Redacción rigurosa de cada capítulo en LaTeX, vinculación dinámica de fragmentos de código desde `R/`, inserción de gráficas/tablas generadas e interpretación basada estrictamente en `outputs/resumenes/`. | `latex/cap1_descriptivo/` a `latex/cap4_uso/`, `latex/bibliografia/` |
| **Agente 3: DevOps, Compilador y Auditor CLI** | **OpenCode** (Terminal TUI/CLI) | Ejecución limpia y desatendida del pipeline (`Rscript`), compilación de LaTeX (`latexmk`), depuración de logs/errores de compilación, auditoría numérica cruzada (`outputs/` vs `latex/`) y control de versiones en Git. | `scripts/`, `latex/main.tex`, `latex/config/`, automatización CLI |

### 2.2 ¿Por qué esta distribución?

* **Kiro como Arquitecto y Guardián de Especificaciones:** Kiro sobresale por su flujo *Spec-Driven Development*. En lugar de improvisar el análisis (*vibe coding*), primero genera las especificaciones exactas de cada capítulo, los criterios de aceptación estadísticos y los **Hooks** (por ejemplo, un hook que al guardar un archivo `.tex` valide que no existan cifras inventadas o referencias rotas, o que al guardar un `.R` ejecute una comprobación de sintaxis).
* **Cursor como Analista Estadístico en R (y Redactor Interactivo):** El modelamiento de regresión es **iterativo por naturaleza**: las decisiones del Capítulo 2 (transformaciones, interacciones, eliminación de variables) y del Capítulo 3 (correcciones ante heterocedasticidad o multicolinealidad) dependen de observar gráficas reales y tablas de `summary()`. Cursor permite inspeccionar visualmente los gráficos generados, iterar rápido sobre múltiples scripts de R y mantener reglas específicas por extensión de archivo en `.cursor/rules/`.
* **OpenCode como Motor de Ejecución, Compilación y Auditoría:** Al vivir en la terminal, OpenCode es ideal para correr pipelines pesados sin bloquear el IDE: ejecutar consultas a la API de Datos Abiertos, correr los 4 scripts de R en orden limpio (verificando reproducibilidad desde cero), compilar `latexmk -pdf -interaction=nonstopmode`, diagnosticar *warnings* de LaTeX (`Overfull \hbox`, citas indefinidas) y ejecutar scripts de auditoría que verifiquen que cada número citado en el texto coincide con el valor calculado por R.

> **Regla de Oro de Concurrencia:** Nunca permitas que dos agentes editen la misma carpeta al mismo tiempo. Trabaja por **fases secuenciales por capítulo** o usando ramas de Git (`feat/r-cap1`, `feat/latex-cap1`) integradas tras pasar la verificación de OpenCode/Kiro.

---

## 3. Estructura del Sistema de Archivos

La estructura cumple estrictamente con la separación solicitada: una carpeta principal `latex/` subdividida en una carpeta por capítulo, y una carpeta principal `R/` con un script dedicado a cada capítulo, más directorios de soporte para datos, salidas compartidas y coordinación entre agentes.

```text
proyecto_saber11_mrlm/
│
├── AGENTS.md                           # Reglas universales leídas por Kiro, Cursor y OpenCode
├── Makefile                            # Orquestación reproducible (make r_all, make pdf, make verify)
│
├── .kiro/                              # Configuración del Agente Arquitecto (Kiro)
│   ├── steering/
│   │   ├── estadistica_mrlm.md         # Lineamientos teóricos, pruebas y notación matemática
│   │   ├── estandar_r.md               # Convenciones de código R, ggplot2 y exportación
│   │   └── estandar_latex.md           # Estilo académico, citas, tablas y zero-hallucination
│   ├── specs/
│   │   └── saber11-regresion/
│   │       ├── requirements.md         # Requisitos exactos de la rúbrica
│   │       ├── design.md               # Contrato de variables, artefactos y arquitectura
│   │       └── tasks.md                # Lista verificable de tareas por capítulo
│   └── hooks/
│       └── validar_artefactos.json     # Hook automático de verificación al guardar
│
├── .cursor/                            # Configuración del Agente Estadístico / Redactor (Cursor)
│   └── rules/
│       ├── 01-agente-r.mdc             # Reglas aplicadas a R/**/*.R
│       └── 02-agente-latex.mdc         # Reglas aplicadas a latex/**/*.tex
│
├── data/                               # Datos (ignorados en Git si superan límite de tamaño)
│   ├── raw/
│   │   └── saber11_raw.rds             # Descarga original desde datos.gov.co (kgxf-xxbe)
│   └── processed/
│       └── saber11_clean.rds           # Base depurada, variables derivadas y factores ordenados
│
├── R/                                  # UNA CARPETA PARA R: UN SCRIPT POR CAPÍTULO (+ utilidad opcional)
│   ├── 00_descarga_y_limpieza.R        # Ingesta API Socrata/CSV, filtrado de periodo y depuración
│   ├── 01_analisis_descriptivo.R       # Cap. 1: Diccionario, descriptivos, gráficos y asociaciones
│   ├── 02_ajuste_modelo.R              # Cap. 2: Selección de modelo, interacciones, pruebas t y F
│   ├── 03_validacion_modelo.R          # Cap. 3: Bondad de ajuste, residuales, supuestos y VIF
│   └── 04_uso_modelo.R                 # Cap. 4: Perfiles particulares, IC (media) e IP (predicción)
│
├── outputs/                            # Contrato de intercambio R -> LaTeX (Fuente única de verdad)
│   ├── figuras/
│   │   ├── cap1/                       # Gráficos descriptivos (.pdf vectorial + .png preview)
│   │   ├── cap2/                       # Gráficos de interacciones y efectos marginales
│   │   ├── cap3/                       # Diagnósticos residuales (QQ, res vs yhat, res2, Cook)
│   │   └── cap4/                       # Visualización comparativa de IC vs IP por perfil
│   ├── tablas/
│   │   ├── cap1/                       # Tablas .tex generadas automáticamente (kableExtra/modelsummary)
│   │   ├── cap2/                       # Tabla comparativa de modelos, ANOVA y coeficientes
│   │   ├── cap3/                       # Tabla de bondad de ajuste, pruebas de supuestos y VIF
│   │   └── cap4/                       # Tabla de predicciones, IC 95% e IP 95%
│   ├── modelos/
│   │   ├── modelos_candidatos.rds      # Lista de objetos lm() intermedios
│   │   └── modelo_final.rds            # Objeto lm() definitivo para Cap. 3 y Cap. 4
│   └── resumenes/                      # Archivos JSON/MD con métricas exactas para el agente LaTeX
│       ├── cap1_metricas.json
│       ├── cap2_metricas.json
│       ├── cap3_metricas.json
│       └── cap4_metricas.json
│
└── latex/                              # UNA CARPETA PARA LATEX CON SUBCARPETAS POR CAPÍTULO
    ├── main.tex                        # Documento maestro que ensambla configuración y capítulos
    ├── config/
    │   ├── preambulo.tex               # Paquetes (babel, booktabs, amsmath, hyperref, graphicx)
    │   └── estilos_codigo.tex          # Configuración de listings/minted para incrustar scripts R
    ├── bibliografia/
    │   └── referencias.bib             # Referencias ICFES, Datos Abiertos, libros de regresión
    ├── cap1_descriptivo/
    │   └── cap1_descriptivo.tex        # Capítulo 1: Análisis descriptivo de los datos
    ├── cap2_ajuste/
    │   └── cap2_ajuste.tex             # Capítulo 2: Ajuste del modelo de regresión lineal múltiple
    ├── cap3_validacion/
    │   └── cap3_validacion.tex         # Capítulo 3: Validación y diagnóstico residual
    └── cap4_uso/
        └── cap4_uso.tex                # Capítulo 4: Uso del modelo (IC e IP) y conclusiones
```

> **Nota sobre la carpeta `R/`:** Si prefieres estrictamente 4 archivos dentro de `R/` (exactamente uno por capítulo sin `00_descarga_y_limpieza.R`), el bloque de descarga y limpieza puede ubicarse al inicio de `01_analisis_descriptivo.R`, guardando `data/processed/saber11_clean.rds` para que los scripts `02`, `03` y `04` lo carguen directamente.

---

## 4. Estrategia de Datos: Dataset Saber 11 (`kgxf-xxbe`)

### 4.1 Fuente, Acceso y Delimitación Poblacional

* **Fuente oficial:** Instituto Colombiano para la Evaluación de la Educación (ICFES) — Portal Nacional de Datos Abiertos de Colombia.
* **URL:** `https://www.datos.gov.co/Educaci-n/Resultados-nicos-Saber-11/kgxf-xxbe/about_data`
* **Endpoint API Socrata (SODA):** `https://www.datos.gov.co/resource/kgxf-xxbe.json` (o `kgxf-xxbe.csv` / API v3 `https://www.datos.gov.co/api/v3/views/kgxf-xxbe/query.json`).
* **Advertencia crítica para el Agente de R:** El conjunto histórico contiene millones de registros (2010–2022). Descargar la tabla completa sin filtros saturará la memoria RAM y volverá inmanejables las pruebas clásicas de diagnóstico.
* **Protocolo obligatorio de delimitación:**
  1. Filtrar mediante consulta SoQL por **un periodo reciente y masivo de Calendario A** (por ejemplo, `periodo = '20224'`, que corresponde a Saber 11 2022-2) y con `estu_estadoinvestigacion = 'PUBLICAR'`.
  2. Definir explícitamente la **unidad de análisis y estrategia muestral**:
     * *Opción recomendada para rigor estadístico y pruebas clásicas:* Realizar un **muestreo aleatorio estratificado reproducible** (`set.seed(2026)`) de $n = 3\,500$ a $4\,500$ estudiantes (estratificando por `cole_area_ubicacion` y `cole_naturaleza`, o enfocándose en un dominio específico como Bogotá D.C. o Colombia nacional).
     * *Justificación técnica:* La función `shapiro.test()` en R tiene un límite estricto de $n \le 5\,000$ observaciones; además, con $n > 50\,000$, casi cualquier desviación mínima rechaza las pruebas de normalidad y homocedasticidad por exceso de potencia estadística, y los gráficos de dispersión sufren sobreposición severa (*overplotting*). Mantener $n \in [3\,000, 4\,500]$ garantiza alta precisión de los estimadores $\hat{\beta}_j$, validez de las pruebas diagnósticas del curso y gráficos legibles.

### 4.2 Selección de Variables (Estrictamente Ajenas a las Pruebas Saber 11)

* **Variable Respuesta ($Y$):**
  * `punt_global`: Puntaje global del examen Saber 11. Cuantitativa continua (escala de $0$ a $500$ puntos).
* **Variables Prohibidas como Explicativas ($X$):**
  * Quedan **estrictamente prohibidas** todas las puntuaciones y niveles de desempeño del examen: `punt_matematicas`, `punt_lectura_critica`, `punt_c_naturales`, `punt_sociales_ciudadanas`, `punt_ingles`, `desemp_ingles`.
* **Variables Explicativas Exógenas Disponibles en `kgxf-xxbe`:**
  Es importante advertir al Agente de R que **este conjunto de datos no contiene una columna directa de ingresos monetarios en pesos**, por lo que el nivel económico del hogar se operacionaliza mediante el estrato socioeconómico y variables *proxy* de riqueza/activos y capital humano:

| Variable Original / Derivada | Tipo y Unidad | Descripción y Rol Analítico |
| :--- | :--- | :--- |
| `fami_estratovivienda` | Categórica ordinal (Estrato 1 a 6, Sin Estrato) | Estrato socioeconómico de la vivienda (*proxy* principal de ingreso/capacidad económica). Categoría base sugerida: `Estrato 1`. |
| `cole_naturaleza` | Categórica dicotómica (`OFICIAL`, `NO OFICIAL`) | Tipo de colegio (público vs. privado). Categoría base: `OFICIAL`. |
| `cole_area_ubicacion` | Categórica dicotómica (`URBANO`, `RURAL`) | Zona de ubicación del colegio. Categoría base: `RURAL`. |
| `cole_jornada` | Categórica nominal (`COMPLETA`, `MAÑANA`, `TARDE`, `NOCHE`, `SABATINA`, `UNICA`) | Jornada escolar (se recomienda agrupar categorías minoritarias con justificación en Cap. 1 si hay celdas muy pequeñas). |
| `cole_bilingue` | Categórica dicotómica (`S`, `N`) | Indica si el establecimiento educativo es bilingüe. |
| `fami_educacionmadre` | Categórica ordinal (agrupable en 4–5 niveles claros) | Máximo nivel educativo alcanzado por la madre (*proxy* clave de capital cultural). |
| `fami_educacionpadre` | Categórica ordinal | Máximo nivel educativo alcanzado por el padre (evaluar posible colinealidad con educación de la madre en Cap. 3). |
| `fami_tieneinternet` | Categórica dicotómica (`Si`, `No`) | Acceso a internet en el hogar. |
| `fami_tienecomputador` | Categórica dicotómica (`Si`, `No`) | Tenencia de computador en el hogar. |
| `fami_tieneautomovil` | Categórica dicotómica (`Si`, `No`) | Tenencia de automóvil (*proxy* adicional de nivel de ingresos). |
| `estu_genero` | Categórica dicotómica (`F`, `M`) | Género del estudiante. |
| **`edad_anios`** *(Derivada)* | **Cuantitativa continua (años)** | Calculada a partir de `estu_fechanacimiento` hasta la fecha de aplicación del periodo elegido (filtrando errores de digitación como edades $< 14$ o $> 30$ años). Permite explorar efectos lineales y cuadráticos ($\text{edad}^2$). |
| **`indice_hacinamiento`** *(Derivada)* | **Cuantitativa continua (personas/cuarto)** | Cociente entre el número numérico codificado de `fami_personashogar` y `fami_cuartoshogar`. Mide condiciones habitacionales del hogar. |
| **`indice_activos`** *(Opcional derivada)* | **Cuantitativa discreta ($0$ a $4$)** | Suma de tenencia de internet, computador, automóvil y lavadora (`fami_tienelavadora`). *Nota:* Si se usa este índice en el modelo, no incluir simultáneamente las 4 dummies individuales para evitar multicolinealidad perfecta. |

---

## 5. Plan Detallado por Capítulo (Tareas del Agente R y Agente LaTeX)

### Capítulo 1: Análisis Descriptivo de los Datos

* **Script R:** `R/01_analisis_descriptivo.R` (consumiendo `data/processed/saber11_clean.rds` generado por `00_descarga_y_limpieza.R`).
* **Carpeta LaTeX:** `latex/cap1_descriptivo/cap1_descriptivo.tex`.

#### Tareas del Agente de R (Cursor)
1. **Auditoria de datos y limpieza documentada:** reportar el número inicial de registros descargados, el manejo de valores faltantes (`NA`, vacíos, `"Sin Estrato"`), depuración de fechas de nacimiento atípicas y tamaño muestral final $n$.
2. **Diccionario y estadísticas univariadas:** exportar tabla `.tex` (`outputs/tablas/cap1/resumen_descriptivo.tex`) con media, desviación estándar, mediana, IQR, mínimo y máximo para variables numéricas, y frecuencias absolutas/relativas para categóricas.
3. **Formulación de hipótesis a probar:** definir al menos 5 hipótesis sustantivas claras antes de modelar (ej., brecha urbano-rural, efecto diferencial del tipo de colegio según estrato, rendimientos decrecientes o negativos de la extraedad, impacto del acceso a internet/computador y educación materna).
4. **Gráficas exploratorias (`ggplot2`, tema limpio `theme_minimal()`, paleta accesible):**
   * Histograma y densidad de `punt_global` con media y mediana marcadas.
   * Boxplots comparativos de `punt_global` por `fami_estratovivienda`, `cole_naturaleza`, `cole_area_ubicacion` y `fami_educacionmadre`.
   * Gráficos de dispersión con curva suavizada (`geom_smooth`) de `punt_global` frente a `edad_anios` e `indice_hacinamiento`.
   * Gráfico exploratorio de posibles interacciones (ej. medias de `punt_global` por estrato diferenciadas por `cole_naturaleza`, o por zona diferenciadas por `fami_tieneinternet`).
5. **Medidas de asociación entre variables:**
   * Matriz de correlación de Pearson y Spearman entre `punt_global`, `edad_anios`, `indice_hacinamiento` (y `indice_activos`).
   * Medidas de asociación entre categóricas y `punt_global`: coeficiente eta cuadrado ($\eta^2$) vía ANOVA de una vía y pruebas $t$ / Wilcoxon para dicotómicas.
   * Asociación entre predictores categóricos: $V$ de Cramér (para anticipar posibles fuentes de multicolinealidad entre estrato, colegio privado, educación parental y activos).
6. **Exportar `outputs/resumenes/cap1_metricas.json`.**

#### Tareas del Agente de LaTeX
* Redactar la introducción del problema, la tabla formal de descripción de variables (definición, unidad de medición, escala, fuente ICFES), el planteamiento formal de hipótesis, insertar los bloques de código de `R/01_analisis_descriptivo.R`, incluir las figuras/tablas y redactar interpretaciones estadísticas que conecten los patrones descriptivos con las hipótesis planteadas.

---

### Capítulo 2: Ajuste del Modelo de Regresión Lineal Múltiple

* **Script R:** `R/02_ajuste_modelo.R`.
* **Carpeta LaTeX:** `latex/cap2_ajuste/cap2_ajuste.tex`.

#### Tareas del Agente de R (Cursor)
1. **Formulación teórica:** especificar el modelo general $y_i = \beta_0 + \beta_1 x_{i1} + \cdots + \beta_k x_{ik} + e_i$, con $e_i \stackrel{iid}{\sim} N(0, \sigma^2)$, estimado por Mínimos Cuadrados Ordinarios $\hat{\boldsymbol{\beta}} = (\mathbf{X}'\mathbf{X})^{-1}\mathbf{X}'\mathbf{y}$.
2. **Construcción secuencial y documentada del modelo (explicar cómo se llegó al modelo final):**
   * **Modelo 1 (Base aditivo):** incluir todas las variables exógenas principales relevantes.
   * **Modelo 2 (Exploración funcional / no linealidades):** evaluar términos polinómicos (ej., `edad_anios + I(edad_anios^2)`) y comparar posibles transformaciones de la respuesta (modelo lineal en $Y$ vs. modelo log-lineal en $\ln(Y)$ evaluando comportamiento de residuales y $R^2$, recordando explícitamente que el **AIC solo compara modelos con la misma variable respuesta**).
   * **Modelo 3 (Evaluación de interacciones):** probar interacciones con sustento socioeducativo, por ejemplo:
     * `cole_naturaleza * fami_estratovivienda` (¿el beneficio de un colegio privado varía según el estrato?).
     * `cole_area_ubicacion * fami_tieneinternet` (¿el acceso a internet tiene mayor retorno en zonas rurales o urbanas?).
     * `edad_anios * cole_naturaleza` o `fami_educacionmadre * cole_area_ubicacion`.
   * **Modelo 4 (Selección parsimoniosa):** aplicar selección paso a paso (`step()` con criterio AIC y/o BIC) junto con pruebas $F$ parciales (`anova(mod_reducido, mod_completo)`) para justificar cada término retenido o eliminado, respetando siempre la jerarquía de variables categóricas (si una categoría entra, se mantienen todas sus *dummies* o se reagrupan teóricamente) y el principio de significancia científica frente a la puramente estadística.
3. **Inferencia sobre los parámetros del modelo final:**
   * Prueba global de significancia ($H_0: \beta_1 = \cdots = \beta_k = 0$) y Tabla ANOVA completa ($SC_{\text{modelo}}$, $SC_{\text{res}}$, $SC_{\text{total}}$, $F_0$, valor-$p$).
   * Pruebas individuales $t$ ($H_0: \beta_j = 0$ vs. $H_a: \beta_j \neq 0$) e intervalos de confianza al $95\%$ (`confint(modelo_final)`).
   * Si se incluye término cuadrático (ej. $\text{edad}^2$) o interacciones complejas, calcular efectos marginales promedio con el paquete `margins` (`margins::margins(modelo_final)`) y generar gráficos de efectos/interacciones.
4. **Guardar `outputs/modelos/modelo_final.rds`, tablas `.tex` comparativas y `outputs/resumenes/cap2_metricas.json`.**

#### Tareas del Agente de LaTeX
* Documentar paso a paso el proceso de selección (tabla comparativa de modelos candidatos), presentar la ecuación explícita del modelo ajustado final, incrustar el código de `R/02_ajuste_modelo.R` y desarrollar **interpretaciones no triviales** de los coeficientes:
  * Significado del intercepto (aclarando si tiene o no sentido empírico cuando las continuas valen cero).
  * Interpretación *ceteris paribus* de variables numéricas y *dummies* respecto a su categoría de referencia.
  * Interpretación de **efectos condicionales** en presencia de interacciones (ej. diferencia esperada entre colegio privado y oficial en estrato 1 vs. estrato 5).
  * Interpretación de **cambios simultáneos** en dos o más covariables y efectos marginales (o porcentuales $(e^{\hat{\beta}_j} - 1)\times 100\%$ si se adoptara transformación logarítmica).

---

### Capítulo 3: Validación del Modelo

* **Script R:** `R/03_validacion_modelo.R` (cargando `outputs/modelos/modelo_final.rds`).
* **Carpeta LaTeX:** `latex/cap3_validacion/cap3_validacion.tex`.

#### Tareas del Agente de R (Cursor)
1. **Medidas de bondad de ajuste:** calcular y tabular $R^2$, $R^2_{\text{adj}}$, varianza residual ($\hat{\sigma}^2$), error estándar residual ($\hat{\sigma}$), AIC y BIC, comparando el modelo final frente a los modelos candidatos del Capítulo 2.
2. **Análisis residual completo (alineado con los supuestos teóricos de $e_i$):**
   * **Omisión de variables y linealidad:** graficar residuales $r_i$ vs. valores ajustados $\hat{y}_i$ (`geom_smooth()`), $r_i$ vs. cada variable explicativa numérica y categórica (`geom_boxplot()`), y $r_i$ vs. al menos una variable exógena descartada para verificar ausencia de patrones sistemáticos.
   * **Supuesto de media cero ($E(e_i) = 0$):** gráfico de $r_i$ con referencia en $0$ y prueba $t$ de una muestra (`t.test(res)`).
   * **Supuesto de homocedasticidad ($\text{Var}(e_i) = \sigma^2$):**
     * Gráficos de $r_i^2$ vs. $\hat{y}_i$ y $\sqrt{|r_i|}$ vs. $\hat{y}_i$.
     * Prueba de Breusch-Pagan (regresión auxiliar `lm(res2 ~ ...)` y `lmtest::bptest(modelo_final)`).
     * Pruebas de Bartlett (`bartlett.test`) y Levene (`car::leveneTest`) agrupando $\hat{y}_i$ en cuantiles o grupos clave.
     * *Plan de contingencia:* Si se rechaza homocedasticidad, documentar el diagnóstico, probar si una transformación estabiliza la varianza y/o calcular errores estándar robustos de White (`sandwich::vcovHC(..., type = "HC3")` + `lmtest::coeftest`) como análisis de sensibilidad para verificar si cambian las conclusiones inferenciales.
   * **Supuesto de incorrelación ($\text{Cov}(e_i, e_j) = 0$):** explicar explícitamente la naturaleza de **corte transversal** de los datos (donde no existe autocorrelación temporal secuencial), complementando con una verificación de Durbin-Watson (`lmtest::dwtest`) y una reflexión crítica sobre posible agrupamiento por institución educativa.
   * **Supuesto de normalidad ($e_i \sim N(0, \sigma^2)$):**
     * Histograma de residuales con curva normal teórica superpuesta.
     * Gráfico Cuantil-Cuantil (`qqnorm` / `geom_qq` + `geom_qq_line`).
     * Las cuatro pruebas formales de normalidad: Shapiro-Wilk (`shapiro.test`), Kolmogorov-Smirnov (`ks.test`), Anderson-Darling (`nortest::ad.test`) y Jarque-Bera (`tseries::jarque.bera.test`).
   * **Diagnóstico de multicolinealidad:**
     * Factor de Inflación de Varianza (VIF / GVIF ajustado para factores mediante `car::vif(modelo_final)`).
     * Diagnósticos globales e individuales con `mctest::omcdiag` e `mctest::imcdiag` (sobre la matriz de diseño si hay factores).
     * Si algún predictor presenta $\text{VIF} > 5$ (o $\text{GVIF}^{1/(2\cdot\text{df})} > 2.2$), documentar la acción correctiva (p. ej. reagrupar o retirar redundancias entre `fami_educacionmadre` y `fami_educacionpadre`).
   * **Observaciones atípicas e influyentes:** analizar leverages $h_{ii}$ (diagonal de $\mathbf{H} = \mathbf{X}(\mathbf{X}'\mathbf{X})^{-1}\mathbf{X}'$), residuales estudentizados y distancia de Cook, verificando la estabilidad de los coeficientes con y sin puntos influyentes extremos.
3. **Exportar gráficos en `outputs/figuras/cap3/`, tablas en `outputs/tablas/cap3/` y `outputs/resumenes/cap3_metricas.json`.**

#### Tareas del Agente de LaTeX
* Presentar el resumen de bondad de ajuste, insertar el código de `R/03_validacion_modelo.R` por subsecciones (cada supuesto seguido de su código, gráfico/tabla e interpretación crítica), y cerrar el capítulo con un veredicto honesto y técnicamente fundamentado sobre la validez de la inferencia del modelo.

---

### Capítulo 4: Uso del Modelo (Intervalos de Confianza y de Predicción)

* **Script R:** `R/04_uso_modelo.R` (cargando `outputs/modelos/modelo_final.rds`).
* **Carpeta LaTeX:** `latex/cap4_uso/cap4_uso.tex`.

#### Tareas del Agente de R (Cursor)
1. **Diseño de perfiles particulares relevantes ($\mathbf{x}_0$):** construir un `data.frame` con 4 a 6 perfiles bien justificados dentro del rango observado de los datos (evitando extrapolación), por ejemplo:
   * **Perfil 1 (Vulnerabilidad alta):** Zona rural, colegio oficial, estrato 1, sin internet ni computador, madre con primaria, hacinamiento alto, edad 18 años.
   * **Perfil 2 (Estudiante típico / promedio nacional):** Zona urbana, colegio oficial, estrato 2–3, con internet, madre con secundaria completa, hacinamiento y edad en la mediana muestral.
   * **Perfil 3 (Escenario de intervención tecnológica rural):** Igual al Perfil 1, pero con acceso a internet y computador (para cuantificar el cambio esperado).
   * **Perfil 4 (Ventaja socioeconómica alta):** Zona urbana, colegio privado bilingüe, estrato 5–6, con internet y computador, madre con educación superior/posgrado, hacinamiento bajo, edad 17 años.
2. **Cálculo de estimación puntual e intervalos al $95\%$:**
   * Respuesta media esperada e **Intervalo de Confianza (IC)**:
     $$\hat{\mu}_{y|\mathbf{x}_0} = \mathbf{x}_0'\hat{\boldsymbol{\beta}}, \qquad \text{IC}_{1-\alpha}(\mu_{y|\mathbf{x}_0}) = \hat{\mu}_{y|\mathbf{x}_0} \pm t_{n-p,\,1-\alpha/2}\sqrt{\hat{\sigma}^2\,\mathbf{x}_0'(\mathbf{X}'\mathbf{X})^{-1}\mathbf{x}_0}$$
     ejecutado en R con `predict(modelo_final, newdata = perfiles, interval = "confidence", level = 0.95)`.
   * Nueva observación individual e **Intervalo de Predicción (IP)**:
     $$\text{IP}_{1-\alpha}(y_0) = \hat{y}_0 \pm t_{n-p,\,1-\alpha/2}\sqrt{\hat{\sigma}^2\left(1 + \mathbf{x}_0'(\mathbf{X}'\mathbf{X})^{-1}\mathbf{x}_0\right)}$$
     ejecutado en R con `predict(modelo_final, newdata = perfiles, interval = "prediction", level = 0.95)`.
   * *(Si el modelo final fuera log-lineal en $\ln(Y)$, realizar la re-transformación cuidadosa y aclarar su interpretación sobre la mediana/media geométrica).*
3. **Visualización y exportación:**
   * Gráfico comparativo tipo *forest/interval plot* que muestre simultáneamente el punto estimado, la banda estrecha del IC (95%) y la banda más amplia del IP (95%) para cada perfil.
   * Tabla `.tex` en `outputs/tablas/cap4/intervalos_perfiles.tex` con límites inferior, superior y amplitud de IC e IP.
   * Exportar `outputs/resumenes/cap4_metricas.json`.

#### Tareas del Agente de LaTeX
* Explicar la diferencia conceptual y matemática entre el intervalo de confianza para la media condicional y el intervalo de predicción para un estudiante individual, incrustar el código de `R/04_uso_modelo.R`, interpretar las amplitudes obtenidas para cada perfil y redactar las conclusiones generales y limitaciones del estudio.

---

## 6. Protocolo de Sincronización entre Agentes (Cero Alucinaciones)

El riesgo principal en proyectos multi-agente de análisis de datos y LaTeX es la **desincronización**: que el agente de LaTeX invente cifras o transcriba código R diferente al ejecutado. Para eliminarlo por completo, se imponen tres mecanismos obligatorios:

### 6.1 Inclusión Dinámica de Código R en LaTeX
Los scripts de R deben delimitar bloques lógicos con comentarios etiquetados (por ejemplo, `# @chunk: carga_datos` ... `# @endchunk`), o referenciarse por rangos/secciones mediante el paquete `listings` en LaTeX:

```latex
\lstinputlisting[
  language=R,
  caption={Ajuste del modelo lineal múltiple y prueba ANOVA global.},
  label={lst:cap2_modelo},
  linerange={25-58}
]{../R/02_ajuste_modelo.R}
```

De esta forma, **el código que aparece en el PDF es siempre el código real ejecutado por R**, evitando errores de copiado manual.

### 6.2 Contratos JSON de Resultados (`outputs/resumenes/`)
Cada script de R debe finalizar escribiendo un archivo `.json` (usando `jsonlite::write_json(..., pretty = TRUE, auto_unbox = TRUE)`) con todas las cifras exactas que se mencionarán en el texto (tamaño muestral, $R^2$, $R^2_{\text{adj}}$, $F$, $p$-valores, coeficientes, límites de IC/IP).

**Regla estricta para el Agente de LaTeX:** Toda cifra escrita en prosa dentro de los archivos `.tex` debe provenir directamente de `outputs/resumenes/capX_metricas.json` o de las tablas generadas en `outputs/tablas/capX/`.

### 6.3 Tablas LaTeX Generadas Automáticamente por R
El Agente de R debe generar tablas limpias en formato `booktabs` usando `modelsummary`, `kableExtra` o `xtable` directamente hacia `outputs/tablas/capX/*.tex`. El Agente de LaTeX solo las incluye con `\input{../outputs/tablas/cap2/tabla_modelos.tex}` y redacta su título, etiqueta e interpretación.

---

## 7. Cronograma de Ejecución por Fases (Flujo de Trabajo)

```text
[Fase 0: Kiro]          -> Crear estructura de carpetas, AGENTS.md, Steering y Spec.
        │
        ▼
[Fase 1: Cursor (R)]    -> Desarrollar 00_descarga_y_limpieza.R y 01_analisis_descriptivo.R.
[Fase 1b: OpenCode]     -> Ejecutar Rscript en limpio y verificar outputs/cap1/.
[Fase 1c: Agente LaTeX] -> Redactar latex/cap1_descriptivo/cap1_descriptivo.tex.
        │
        ▼
[Fase 2: Cursor (R)]    -> Desarrollar 02_ajuste_modelo.R (iterar modelos, interacciones, step).
[Fase 2b: OpenCode]     -> Ejecutar Rscript, verificar modelo_final.rds y outputs/cap2/.
[Fase 2c: Agente LaTeX] -> Redactar latex/cap2_ajuste/cap2_ajuste.tex.
        │
        ▼
[Fase 3: Cursor (R)]    -> Desarrollar 03_validacion_modelo.R (supuestos, VIF, residuales).
        │                  (Si se detecta problema severo -> bucle controlado a Fase 2).
[Fase 3b: OpenCode]     -> Ejecutar Rscript y verificar outputs/cap3/.
[Fase 3c: Agente LaTeX] -> Redactar latex/cap3_validacion/cap3_validacion.tex.
        │
        ▼
[Fase 4: Cursor (R)]    -> Desarrollar 04_uso_modelo.R (perfiles, IC 95% e IP 95%).
[Fase 4b: OpenCode]     -> Ejecutar pipeline completo (make all) + compilar latex/main.tex.
[Fase 4c: Agente LaTeX] -> Redactar latex/cap4_uso/cap4_uso.tex y conclusiones.
        │
        ▼
[Fase 5: Kiro + OpenCode] -> Auditoría final contra rúbrica, revisión de logs PDF y entrega.
```

---

## 8. Plantillas de Configuración Listas para Implementar

### 8.1 Archivo Raíz `AGENTS.md` (Compartido por Kiro, Cursor y OpenCode)

```markdown
# AGENTS.md - Proyecto MRLM Saber 11 (Colombia)

## Reglas Globales Inquebrantables
1. Variable respuesta: `punt_global` (Saber 11, Datos Abiertos ID: kgxf-xxbe).
2. PROHIBIDO usar como predictoras las variables de puntajes o desempeño del examen:
   `punt_matematicas`, `punt_lectura_critica`, `punt_c_naturales`,
   `punt_sociales_ciudadanas`, `punt_ingles`, `desemp_ingles`.
3. Todas las variables explicativas deben ser exógenas (estrato, tipo de colegio,
   zona urbana/rural, educación de padres, activos del hogar, edad, hacinamiento, etc.).
4. Reproducibilidad obligatoria: usar siempre `set.seed(2026)` y rutas relativas
   desde la raíz del repositorio.
5. Cero alucinaciones: el agente de LaTeX solo puede citar cifras existentes en
   `outputs/resumenes/*.json` o `outputs/tablas/**/*.tex`.
6. Todo bloque de código R incluido en el documento LaTeX debe estar acompañado de
   (a) explicación técnica de qué hace el código y (b) interpretación estadística de
   su salida.
7. Idioma del informe y comentarios principales: Español académico formal.
```

### 8.2 Reglas Específicas para Cursor (`.cursor/rules/`)

* **`.cursor/rules/01-agente-r.mdc`** (Scope: `R/**/*.R`):
  * Paquetes estándar permitidos: `tidyverse`, `httr2`/`jsonlite`, `janitor`, `car`, `lmtest`, `nortest`, `tseries`, `mctest`, `margins`, `sandwich`, `modelsummary`, `kableExtra`, `patchwork`.
  * Cada gráfico debe guardarse en PDF vectorial (`width = 7, height = 4.5`) y en PNG (`dpi = 300`) dentro de `outputs/figuras/capX/`.
  * Al final de cada script, guardar métricas clave en `outputs/resumenes/capX_metricas.json`.
  * Nunca usar `setwd()` con rutas absolutas; usar `here::here()` o rutas relativas desde la raíz.

* **`.cursor/rules/02-agente-latex.mdc`** (Scope: `latex/**/*.tex`):
  * No modificar archivos dentro de `R/` ni `outputs/`.
  * Compilar sin errores con `pdflatex` / `latexmk` en UTF-8 (`\usepackage[spanish,es-tabla]{babel}`).
  * Usar `\lstinputlisting` para referenciar código desde `../R/` y `\input` para tablas desde `../outputs/tablas/`.
  * Usar notación matemática consistente: $\hat{\beta}_j$, $\hat{y}_i$, $r_i$, $R^2_{\text{adj}}$, $\hat{\sigma}^2$, $H_0$, $H_a$.

### 8.3 Prompt Inicial Sugerido para Kiro (Arranque del Proyecto)

```text
Crea una Spec en .kiro/specs/saber11-regresion/ basada en el documento
plan_trabajo_agentes_saber11.md. Genera:
1) requirements.md con criterios de aceptación verificables para los 4 capítulos y
   la prohibición estricta de usar sub-puntajes del examen como covariables.
2) design.md con el esquema exacto de los archivos JSON en outputs/resumenes/ y
   la estructura de carpetas (R/ con 1 script por capítulo y latex/ con 1 carpeta
   por capítulo).
3) tasks.md dividiendo las tareas por agente (R vs LaTeX vs Verificación CLI).
```

### 8.4 Comandos de Orquestación para OpenCode (`Makefile`)

```makefile
.PHONY: r_all pdf clean verify

r_all:
	Rscript R/00_descarga_y_limpieza.R
	Rscript R/01_analisis_descriptivo.R
	Rscript R/02_ajuste_modelo.R
	Rscript R/03_validacion_modelo.R
	Rscript R/04_uso_modelo.R

pdf:
	cd latex && latexmk -pdf -interaction=nonstopmode -file-line-error main.tex

verify:
	@echo "Verificando existencia de métricas JSON y figuras..."
	@test -f outputs/resumenes/cap1_metricas.json
	@test -f outputs/resumenes/cap2_metricas.json
	@test -f outputs/resumenes/cap3_metricas.json
	@test -f outputs/resumenes/cap4_metricas.json
	@echo "Verificando warnings críticos en main.log..."
	@! grep -E "LaTeX Warning: Reference .* undefined|Emergency stop" latex/main.log
	@echo "Verificación completada con éxito."

all: r_all pdf verify
```

---

## 9. Checklist de Auditoría Final (Control de Calidad antes de Entregar)

Antes de cerrar el proyecto, el Agente QA (**Kiro**) y el Agente CLI (**OpenCode**) deben validar cada ítem:

- [ ] **Exogeneidad:** Ninguna variable explicativa proviene de puntajes o niveles de desempeño de la prueba Saber 11.
- [ ] **Estructura de archivos:** Existen `R/` (scripts por capítulo) y `latex/` (subcarpetas por capítulo + `main.tex`).
- [ ] **Capítulo 1:** Incluye tabla completa de variables (definición, unidad, fuente), hipótesis formales, gráficas legibles y medidas de asociación (Pearson/Spearman, $\eta^2$, $V$ de Cramér).
- [ ] **Capítulo 2:** Explica paso a paso cómo se llegó al modelo final, evalúa interacciones y transformaciones, presenta pruebas $t$ y $F$, e incluye interpretaciones no triviales (efectos *ceteris paribus*, condicionales y combinados).
- [ ] **Capítulo 3:** Reporta $R^2$, $R^2_{\text{adj}}$, $\hat{\sigma}$, AIC y BIC; verifica omisión de variables, media cero, homocedasticidad (gráficos + Breusch-Pagan/Levene), normalidad (histograma, QQ-plot + 4 pruebas formales), incorrelación y multicolinealidad (VIF y `mctest`).
- [ ] **Capítulo 4:** Presenta perfiles realistas dentro del rango muestral con estimación puntual, IC ($95\%$) e IP ($95\%$), explicando claramente la diferencia entre ambos intervalos.
- [ ] **Integración Código + Interpretación:** Todos los scripts de R aparecen en el PDF compilado acompañados de su explicación e interpretación correspondiente, sin cifras desfasadas ni errores de compilación LaTeX.