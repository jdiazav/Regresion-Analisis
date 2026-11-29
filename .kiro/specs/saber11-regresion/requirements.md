# Requisitos — MRLM Saber 11 (Colombia)

Fuente autoritativa: `Plan de trabajo.md` y `AGENTS.MD`. Este documento traduce
esos lineamientos en requisitos con criterios de aceptación **verificables** para
los cuatro capítulos del informe, más los requisitos transversales.

Convención de criterios: formato EARS (Easy Approach to Requirements Syntax).
Cada criterio es comprobable por inspección de artefactos (`outputs/`, `latex/`) o
por un comando de CLI (`make verify`, `grep`, `Rscript`).

---

## R0. Requisitos transversales (reglas globales inquebrantables)

Derivados de `AGENTS.MD`. Aplican a todos los capítulos.

### R0.1 Variable respuesta
- **CUANDO** se ajuste cualquier modelo, **EL SISTEMA DEBERÁ** usar `punt_global`
  como única variable respuesta `Y`.
- **Verificable:** la fórmula de todo objeto `lm()` en `R/` tiene `punt_global ~ ...`
  en el lado izquierdo.

### R0.2 Prohibición estricta de sub-puntajes como covariables (CRÍTICO)
- **EL SISTEMA NO DEBERÁ** incluir como predictoras ninguna de:
  `punt_matematicas`, `punt_lectura_critica`, `punt_c_naturales`,
  `punt_sociales_ciudadanas`, `punt_ingles`, `desemp_ingles`.
- **CUANDO** se construya la matriz de diseño o cualquier fórmula del lado derecho
  (`~`), **EL SISTEMA NO DEBERÁ** referenciar esas seis variables ni derivadas de
  ellas (sumas, promedios, recodificaciones).
- **Verificable (CLI):** los seis nombres no aparecen a la derecha de `~` en ningún
  script de `R/`, y no figuran en el vector de predictores serializado en los JSON
  (ver `design.md`, campo `predictores`). Comando de referencia:
  `grep -nE "punt_(matematicas|lectura_critica|c_naturales|sociales_ciudadanas|ingles)|desemp_ingles" R/0[2-4]_*.R`
  no debe encontrar coincidencias en el lado derecho de las fórmulas.
- **Verificable (JSON):** `cap2_metricas.json.exogeneidad.prohibidas_en_modelo == false`
  y `cap2_metricas.json.exogeneidad.lista_prohibidas` enumera las seis variables
  confirmando su exclusión.

### R0.3 Exogeneidad de predictores
- **EL SISTEMA DEBERÁ** usar solo predictores exógenos al examen: estrato,
  naturaleza y zona del colegio, jornada, bilingüismo, educación de los padres,
  activos del hogar (internet, computador, automóvil, lavadora), género, edad
  derivada e índice de hacinamiento derivado.
- **Verificable:** el campo `predictores` de cada JSON es subconjunto del catálogo
  exógeno definido en `design.md §3`.

### R0.4 Reproducibilidad
- **CUANDO** un script realice muestreo o cualquier operación aleatoria,
  **EL SISTEMA DEBERÁ** fijar `set.seed(2026)` antes de la operación.
- **EL SISTEMA DEBERÁ** usar rutas relativas desde la raíz del repositorio
  (`here::here()` o relativas); **NO DEBERÁ** usar `setwd()` con rutas absolutas.
- **Verificable (CLI):** `grep -rn "set.seed(2026)" R/` aparece en todo script con
  aleatoriedad; `grep -rn "setwd(" R/` no encuentra rutas absolutas.

### R0.5 Cero alucinaciones (contrato R → LaTeX)
- **EL AGENTE LaTeX NO DEBERÁ** escribir en prosa ninguna cifra que no provenga de
  `outputs/resumenes/*.json` o `outputs/tablas/**/*.tex`.
- **Verificable:** toda cifra numérica citada en un `.tex` tiene correspondencia
  exacta (misma magnitud y redondeo declarado) con un valor del JSON o tabla del
  capítulo. La auditoría cruzada de CLI compara texto vs. JSON.

### R0.6 Código + interpretación en el PDF
- **CUANDO** el informe incluya un bloque de código R, **EL SISTEMA DEBERÁ**
  acompañarlo de (a) explicación técnica de qué hace y (b) interpretación
  estadística de su salida.
- **EL SISTEMA DEBERÁ** incrustar el código mediante `\lstinputlisting` referenciando
  los archivos reales de `R/` (no copias manuales).
- **Verificable:** cada `\lstinputlisting` apunta a un archivo existente bajo `../R/`
  y está seguido de prosa explicativa e interpretativa.

### R0.7 Idioma y notación
- **EL SISTEMA DEBERÁ** redactar el informe y los comentarios principales en español
  académico formal, con notación consistente: `\hat{\beta}_j`, `\hat{y}_i`, `r_i`,
  `R^2_{\text{adj}}`, `\hat{\sigma}^2`, `H_0`, `H_a`.

### R0.8 Estructura de archivos
- **EL SISTEMA DEBERÁ** mantener `R/` con un script por capítulo y `latex/` con una
  subcarpeta por capítulo más `main.tex`, según `design.md §4`.
- **Verificable (CLI):** existen `R/01_analisis_descriptivo.R` .. `R/04_uso_modelo.R`
  y `latex/cap1_descriptivo/` .. `latex/cap4_uso/` y `latex/main.tex`.

### R0.9 Delimitación poblacional y muestral
- **EL SISTEMA DEBERÁ** filtrar un periodo reciente de Calendario A con
  `estu_estadoinvestigacion = 'PUBLICAR'` y producir una muestra reproducible con
  `n ∈ [3000, 4500]` (muestreo aleatorio estratificado con `set.seed(2026)`).
- **Verificable (JSON):** `cap1_metricas.json.muestra.n_final ∈ [3000, 4500]` y
  `cap1_metricas.json.muestra.periodo` documenta el periodo elegido.

---

## R1. Capítulo 1 — Análisis descriptivo

### R1.1 Auditoría y limpieza documentada
- **EL SISTEMA DEBERÁ** reportar registros iniciales, manejo de `NA`/vacíos/"Sin
  Estrato", depuración de fechas de nacimiento atípicas (edad <14 o >30) y `n` final.
- **Verificable (JSON):** `cap1_metricas.json.auditoria` contiene `n_inicial`,
  `n_descartados_na`, `n_descartados_edad`, `n_final`.

### R1.2 Diccionario y estadísticas univariadas
- **EL SISTEMA DEBERÁ** exportar `outputs/tablas/cap1/resumen_descriptivo.tex` con
  media, desviación, mediana, IQR, mínimo y máximo (numéricas) y frecuencias
  absolutas/relativas (categóricas).
- **EL SISTEMA DEBERÁ** presentar en LaTeX la tabla formal de variables con
  definición, unidad de medición, escala y fuente (ICFES).
- **Verificable:** existe el `.tex`; el capítulo 1 lo incluye con `\input`.

### R1.3 Formulación de hipótesis
- **EL SISTEMA DEBERÁ** definir al menos 5 hipótesis sustantivas antes de modelar.
- **Verificable (JSON):** `cap1_metricas.json.hipotesis` es una lista de ≥ 5 ítems,
  cada uno con `id`, `enunciado` y `signo_esperado`.

### R1.4 Gráficas exploratorias
- **EL SISTEMA DEBERÁ** generar, en `outputs/figuras/cap1/` (PDF vectorial + PNG):
  histograma/densidad de `punt_global` con media y mediana; boxplots por estrato,
  naturaleza, zona y educación materna; dispersión con suavizado para `edad_anios`
  e `indice_hacinamiento`; un gráfico exploratorio de interacción.
- **Verificable:** los archivos de figura existen; cada figura tiene `.pdf` y `.png`.

### R1.5 Medidas de asociación
- **EL SISTEMA DEBERÁ** calcular correlaciones de Pearson y Spearman entre
  `punt_global`, `edad_anios`, `indice_hacinamiento` (e `indice_activos`); `eta^2`
  vía ANOVA de una vía y pruebas t/Wilcoxon para dicotómicas; `V` de Cramér entre
  predictores categóricos.
- **Verificable (JSON):** `cap1_metricas.json.asociacion` contiene `pearson`,
  `spearman`, `eta2`, `cramer_v`.

### R1.6 Interpretación en LaTeX
- **EL SISTEMA DEBERÁ** conectar los patrones descriptivos con las hipótesis
  planteadas, citando solo cifras del JSON/tablas del capítulo 1.

---

## R2. Capítulo 2 — Ajuste del modelo

### R2.1 Formulación teórica
- **EL SISTEMA DEBERÁ** especificar el modelo
  `y_i = β0 + β1 x_i1 + ... + βk x_ik + e_i`, con `e_i ~iid N(0, σ²)`, estimado por
  MCO `β̂ = (X'X)^{-1} X'y`.

### R2.2 Construcción secuencial documentada
- **EL SISTEMA DEBERÁ** documentar al menos cuatro etapas: modelo base aditivo;
  exploración funcional (p. ej. `edad_anios + I(edad_anios^2)` y comparación lineal
  vs. log-lineal); evaluación de interacciones con sustento socioeducativo;
  selección parsimoniosa (`step()` por AIC/BIC + pruebas F parciales `anova()`).
- **CUANDO** se comparen modelos por AIC, **EL SISTEMA DEBERÁ** hacerlo solo entre
  modelos con la misma variable respuesta.
- **Verificable (JSON):** `cap2_metricas.json.modelos_candidatos` lista cada etapa
  con `id`, `formula`, `aic`, `bic`, `r2`, `r2_adj`; existe
  `outputs/tablas/cap2/tabla_modelos.tex`.

### R2.3 Inferencia sobre parámetros
- **EL SISTEMA DEBERÁ** reportar la prueba global F con tabla ANOVA completa
  (`SC_modelo`, `SC_res`, `SC_total`, `F0`, valor-p), pruebas t individuales e
  intervalos de confianza al 95% (`confint`).
- **CUANDO** el modelo final incluya términos cuadráticos o interacciones,
  **EL SISTEMA DEBERÁ** calcular efectos marginales (`margins`) y graficarlos.
- **Verificable (JSON):** `cap2_metricas.json.anova_global` y
  `cap2_metricas.json.coeficientes[]` (con `estimador`, `ee`, `t`, `p`, `ic_inf`,
  `ic_sup`).

### R2.4 Persistencia del modelo final
- **EL SISTEMA DEBERÁ** guardar `outputs/modelos/modelo_final.rds` y
  `outputs/modelos/modelos_candidatos.rds`.
- **Verificable (CLI):** ambos `.rds` existen.

### R2.5 Interpretación no trivial en LaTeX
- **EL SISTEMA DEBERÁ** interpretar el intercepto (con/sin sentido empírico),
  efectos *ceteris paribus* de numéricas y dummies, efectos condicionales ante
  interacciones y cambios simultáneos de covariables.
- **Verificable:** el capítulo 2 presenta la ecuación explícita del modelo final.

### R2.6 Exogeneidad confirmada en el modelo
- **EL SISTEMA DEBERÁ** registrar en el JSON la verificación de R0.2.
- **Verificable (JSON):** `cap2_metricas.json.exogeneidad.prohibidas_en_modelo == false`.

---

## R3. Capítulo 3 — Validación del modelo

### R3.1 Bondad de ajuste
- **EL SISTEMA DEBERÁ** calcular y tabular `R²`, `R²_adj`, `σ̂²`, `σ̂`, AIC y BIC,
  comparando el modelo final con los candidatos del capítulo 2.
- **Verificable (JSON):** `cap3_metricas.json.bondad_ajuste` con esas seis métricas.

### R3.2 Análisis residual y supuestos
- **EL SISTEMA DEBERÁ** evaluar:
  - Omisión/linealidad: residuales vs. ajustados y vs. cada predictor, incluida al
    menos una variable exógena descartada.
  - Media cero: gráfico con referencia en 0 y `t.test(res)`.
  - Homocedasticidad: gráficos `r²` y `√|r|` vs. ajustados; Breusch-Pagan
    (`lmtest::bptest`); Bartlett y Levene (`car::leveneTest`). **SI** se rechaza,
    documentar diagnóstico y calcular errores robustos HC3
    (`sandwich::vcovHC` + `lmtest::coeftest`) como sensibilidad.
  - Incorrelación: justificar corte transversal + Durbin-Watson (`lmtest::dwtest`)
    y reflexión sobre agrupamiento por institución.
  - Normalidad: histograma con normal teórica, QQ-plot y las cuatro pruebas
    formales (Shapiro-Wilk, Kolmogorov-Smirnov, Anderson-Darling `nortest::ad.test`,
    Jarque-Bera `tseries::jarque.bera.test`).
  - Multicolinealidad: VIF/GVIF (`car::vif`), `mctest::omcdiag`/`imcdiag`; **SI**
    `VIF > 5` o `GVIF^{1/(2 df)} > 2.2`, documentar acción correctiva.
  - Influencia: leverages `h_ii`, residuales estudentizados y distancia de Cook,
    con chequeo de estabilidad de coeficientes.
- **Verificable (JSON):** `cap3_metricas.json.supuestos` contiene, como mínimo:
  `media_cero`, `homocedasticidad` (bp, bartlett, levene, robustos), `normalidad`
  (shapiro, ks, ad, jb), `incorrelacion` (dw), `multicolinealidad` (vif/gvif),
  `influencia` (n_cook_altos, umbral).
- **Verificable:** las figuras de diagnóstico existen en `outputs/figuras/cap3/`.

### R3.3 Nota sobre Shapiro-Wilk
- **CUANDO** `n > 5000`, **EL SISTEMA NO DEBERÁ** llamar `shapiro.test()` sobre el
  vector completo (límite de R). Como `n ∈ [3000,4500]` (R0.9) esto se cumple por
  construcción; el script debe validar `length(res) <= 5000` antes de la llamada.

### R3.4 Veredicto en LaTeX
- **EL SISTEMA DEBERÁ** cerrar el capítulo con un veredicto honesto sobre la validez
  de la inferencia, cada supuesto seguido de su código, gráfico/tabla e interpretación.

---

## R4. Capítulo 4 — Uso del modelo (IC e IP)

### R4.1 Perfiles particulares
- **EL SISTEMA DEBERÁ** construir de 4 a 6 perfiles `x0` justificados y dentro del
  rango observado (sin extrapolar), incluyendo al menos: vulnerabilidad alta,
  estudiante típico, intervención tecnológica rural y ventaja socioeconómica alta.
- **Verificable (JSON):** `cap4_metricas.json.perfiles[]` con `id`, `descripcion` y
  los valores de cada covariable; `n_perfiles ∈ [4,6]`.

### R4.2 Estimación puntual, IC e IP al 95%
- **EL SISTEMA DEBERÁ** calcular, por perfil, la respuesta media con IC
  (`predict(..., interval="confidence", level=0.95)`) y el IP
  (`predict(..., interval="prediction", level=0.95)`).
- **CUANDO** el modelo final sea log-lineal, **EL SISTEMA DEBERÁ** re-transformar y
  aclarar la interpretación (mediana / media geométrica).
- **Verificable (JSON):** `cap4_metricas.json.intervalos[]` con `fit`, `ic_inf`,
  `ic_sup`, `ip_inf`, `ip_sup`, `amplitud_ic`, `amplitud_ip`; y por construcción
  `amplitud_ip >= amplitud_ic` para cada perfil.

### R4.3 Visualización y tabla
- **EL SISTEMA DEBERÁ** generar un gráfico tipo forest/interval (punto + banda IC +
  banda IP) en `outputs/figuras/cap4/` y la tabla
  `outputs/tablas/cap4/intervalos_perfiles.tex`.
- **Verificable:** ambos artefactos existen.

### R4.4 Interpretación y conclusiones en LaTeX
- **EL SISTEMA DEBERÁ** explicar la diferencia conceptual y matemática entre IC
  (media condicional) e IP (observación individual), interpretar las amplitudes por
  perfil y redactar conclusiones y limitaciones.

---

## R5. Requisitos de verificación (CLI / QA)

### R5.1 Existencia de artefactos
- **Verificable (`make verify`):** existen `outputs/resumenes/cap1..4_metricas.json`.

### R5.2 Compilación limpia
- **EL SISTEMA DEBERÁ** compilar `latex/main.tex` sin `Emergency stop` ni
  referencias indefinidas.
- **Verificable (CLI):**
  `! grep -E "LaTeX Warning: Reference .* undefined|Emergency stop" latex/main.log`.

### R5.3 Auditoría cruzada números
- **EL SISTEMA DEBERÁ** disponer de un script de auditoría que compare cada cifra
  citada en `.tex` contra los JSON/tablas (soporte a R0.5).
- **Verificable:** el script reporta 0 discrepancias antes de la entrega.

### R5.4 Pipeline reproducible
- **Verificable (CLI):** `make all` ejecuta `R/00..04`, compila el PDF y pasa
  `make verify` desde un estado limpio.

---

## R6. Checklist de aceptación final (rúbrica)

- [ ] R0.2 Ningún sub-puntaje/desempeño del examen entra como covariable.
- [ ] R0.8 Estructura `R/` (1 script/cap) y `latex/` (1 carpeta/cap + main.tex).
- [ ] R1 Tabla de variables, ≥5 hipótesis, gráficas legibles y asociaciones
      (Pearson/Spearman, η², V de Cramér).
- [ ] R2 Proceso de selección paso a paso, interacciones/transformaciones, pruebas
      t y F, interpretaciones no triviales.
- [ ] R3 R², R²_adj, σ̂, AIC, BIC; residuales, media cero, homocedasticidad
      (BP/Levene), normalidad (histograma + QQ + 4 pruebas), incorrelación, VIF/mctest.
- [ ] R4 Perfiles dentro de rango con estimación puntual, IC 95% e IP 95% y su
      distinción.
- [ ] R0.6 Todos los scripts R aparecen en el PDF con explicación e interpretación,
      sin cifras desfasadas ni errores de compilación.
