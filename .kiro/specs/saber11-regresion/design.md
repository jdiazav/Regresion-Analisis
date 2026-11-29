# Diseño — MRLM Saber 11 (Colombia)

Este documento define el **contrato técnico** del proyecto: estructura de carpetas,
catálogo de variables (fuente única de verdad), y el **esquema exacto** de los
archivos JSON en `outputs/resumenes/` que sirven de puente entre el agente R y el
agente LaTeX. Deriva de `Plan de trabajo.md §3–§6` y de los requisitos en
`requirements.md`.

---

## 1. Principios de diseño

1. **Fuente única de verdad.** `outputs/` es el único contrato R → LaTeX. El agente
   LaTeX nunca calcula: solo lee JSON y tablas `.tex` y las incrusta.
2. **Un script de R por capítulo.** `R/00` prepara datos; `R/01..04` producen un
   capítulo cada uno. Cada script termina escribiendo su JSON de métricas.
3. **Una carpeta LaTeX por capítulo.** `latex/capN_*/capN_*.tex`, ensamblados por
   `latex/main.tex`.
4. **Reproducibilidad.** `set.seed(2026)`, rutas relativas, sin `setwd()` absoluto.
5. **Exogeneidad garantizada por diseño.** Los predictores permitidos se enumeran en
   §3; los prohibidos se bloquean y se auditan (ver §5, `cap2_metricas.json`).
6. **Redondeo declarado.** Los JSON guardan valores con precisión completa; el
   redondeo para prosa se declara por campo en §6.1 para permitir la auditoría
   cruzada.

---

## 2. Flujo de datos (contratos entre artefactos)

```text
datos.gov.co (kgxf-xxbe)
      │  R/00_descarga_y_limpieza.R   (filtra, deriva, muestrea n∈[3000,4500], set.seed(2026))
      ▼
data/processed/saber11_limpio.rds
      │
      ├─► R/01_analisis_descriptivo.R ─► outputs/{tablas,figuras}/cap1 + resumenes/cap1_metricas.json
      │
      ├─► R/02_ajuste_modelo.R ───────► outputs/modelos/{modelo_final,modelos_candidatos}.rds
      │                                 outputs/{tablas,figuras}/cap2 + resumenes/cap2_metricas.json
      │
      ├─► R/03_validacion_modelo.R ◄── modelo_final.rds
      │                                 outputs/{tablas,figuras}/cap3 + resumenes/cap3_metricas.json
      │
      └─► R/04_uso_modelo.R ◄───────── modelo_final.rds
                                        outputs/{tablas,figuras}/cap4 + resumenes/cap4_metricas.json
      ▼
latex/capN_*/*.tex  ←─ \input{tablas}, \lstinputlisting{../R/..}, cifras de JSON
      ▼
latex/main.tex ─► latexmk ─► main.pdf
```

---

## 3. Catálogo de variables (contrato de datos)

### 3.1 Variable respuesta
| Variable | Tipo | Unidad/escala | Rol |
| :-- | :-- | :-- | :-- |
| `punt_global` | Cuantitativa continua | 0–500 | `Y` (única respuesta) |

### 3.2 Predictores exógenos permitidos (lista cerrada)
| Variable | Tipo | Escala / niveles | Categoría base sugerida |
| :-- | :-- | :-- | :-- |
| `fami_estratovivienda` | Ordinal | Estrato 1–6, Sin Estrato | Estrato 1 |
| `cole_naturaleza` | Dicotómica | OFICIAL / NO OFICIAL | OFICIAL |
| `cole_area_ubicacion` | Dicotómica | URBANO / RURAL | RURAL |
| `cole_jornada` | Nominal | COMPLETA, MAÑANA, TARDE, NOCHE, SABATINA, UNICA | (reagrupar celdas pequeñas, documentar) |
| `cole_bilingue` | Dicotómica | S / N | N |
| `fami_educacionmadre` | Ordinal (4–5 niveles) | de "ninguno" a "posgrado" | menor nivel |
| `fami_educacionpadre` | Ordinal | igual | menor nivel |
| `fami_tieneinternet` | Dicotómica | Si / No | No |
| `fami_tienecomputador` | Dicotómica | Si / No | No |
| `fami_tieneautomovil` | Dicotómica | Si / No | No |
| `estu_genero` | Dicotómica | F / M | F |
| `edad_anios` *(derivada)* | Cuantitativa continua (años) | 14–30 tras depurar | — |
| `indice_hacinamiento` *(derivada)* | Cuantitativa continua (personas/cuarto) | `fami_personashogar / fami_cuartoshogar` | — |
| `indice_activos` *(derivada opcional)* | Cuantitativa discreta 0–4 | suma internet+computador+automóvil+lavadora | — |

Regla: si se usa `indice_activos`, **no** incluir simultáneamente las cuatro dummies
de activos (multicolinealidad perfecta).

### 3.3 Variables PROHIBIDAS como predictoras (bloqueo R0.2)
`punt_matematicas`, `punt_lectura_critica`, `punt_c_naturales`,
`punt_sociales_ciudadanas`, `punt_ingles`, `desemp_ingles`.

Ninguna puede aparecer a la derecha de `~` ni en el campo `predictores` de los JSON.

---

## 4. Estructura de carpetas (contrato de archivos)

```text
Regresion-Analisis/
├── AGENTS.MD
├── Makefile                      # r_all, pdf, verify, all
├── .kiro/
│   ├── steering/                 # estadistica_mrlm.md, estandar_r.md, estandar_latex.md
│   ├── specs/saber11-regresion/  # requirements.md, design.md, tasks.md  (este documento)
│   └── hooks/                    # validar_artefactos.json
├── data/
│   ├── raw/saber11_raw.rds
│   └── processed/saber11_limpio.rds
├── R/                            # UN SCRIPT POR CAPÍTULO
│   ├── 00_descarga_y_limpieza.R
│   ├── 01_analisis_descriptivo.R
│   ├── 02_ajuste_modelo.R
│   ├── 03_validacion_modelo.R
│   └── 04_uso_modelo.R
├── outputs/                      # CONTRATO R -> LaTeX (fuente única de verdad)
│   ├── figuras/cap1 .. cap4/     # .pdf vectorial + .png (dpi 300)
│   ├── tablas/cap1 .. cap4/      # .tex (booktabs)
│   ├── modelos/
│   │   ├── modelos_candidatos.rds
│   │   └── modelo_final.rds
│   └── resumenes/
│       ├── cap1_metricas.json
│       ├── cap2_metricas.json
│       ├── cap3_metricas.json
│       └── cap4_metricas.json
└── latex/                        # UNA CARPETA POR CAPÍTULO
    ├── main.tex
    ├── config/{preambulo.tex, estilos_codigo.tex}
    ├── bibliografia/referencias.bib
    ├── cap1_descriptivo/cap1_descriptivo.tex
    ├── cap2_ajuste/cap2_ajuste.tex
    ├── cap3_validacion/cap3_validacion.tex
    └── cap4_uso/cap4_uso.tex
```

Nombres de figura (convención): `outputs/figuras/capN/<slug>.pdf` y `.png`.
Nombres de tabla (convención): `outputs/tablas/capN/<slug>.tex`.

---

## 5. Convenciones de generación (R)

- Paquetes permitidos: `tidyverse`, `httr2`/`jsonlite`, `janitor`, `car`, `lmtest`,
  `nortest`, `tseries`, `mctest`, `margins`, `sandwich`, `modelsummary`,
  `kableExtra`, `patchwork`, `here`.
- Gráficos: `theme_minimal()`, paleta accesible; guardar PDF (`width=7, height=4.5`)
  y PNG (`dpi=300`).
- Tablas: `booktabs` vía `modelsummary`/`kableExtra`/`xtable` → `.tex` en `outputs/tablas`.
- JSON: escribir con `jsonlite::write_json(x, path, pretty = TRUE, auto_unbox = TRUE,
  digits = NA, na = "null")`.
- Todo script incluye al final un bloque `# === escritura de contrato JSON ===`.

---

## 6. Esquema EXACTO de los JSON (`outputs/resumenes/`)

Reglas comunes a los cuatro archivos:
- Objeto JSON de nivel superior con una clave `meta` obligatoria.
- Números en tipo numérico (no string). `null` para faltantes.
- Los nombres de campo aquí definidos son el contrato que el agente LaTeX consulta.

### 6.0 Bloque `meta` (en los cuatro archivos)
```json
{
  "meta": {
    "capitulo": 1,
    "script": "R/01_analisis_descriptivo.R",
    "fecha_generacion": "2026-01-01T00:00:00Z",
    "seed": 2026,
    "n": 4000,
    "version_contrato": "1.0"
  }
}
```

### 6.1 Redondeo declarado para prosa (auditoría cruzada)
| Magnitud | Decimales en prosa |
| :-- | :-- |
| Puntajes, límites de IC/IP, estimadores de puntaje | 2 |
| R², R²_adj | 4 |
| Coeficientes β̂, errores estándar | 4 |
| Estadísticos (t, F, χ², W, DW) | 3 |
| valores-p | 4 (o "< 0.001") |
| AIC, BIC | 1 |
| VIF / GVIF | 2 |

### 6.2 `cap1_metricas.json`
```json
{
  "meta": { "capitulo": 1, "...": "..." },
  "muestra": {
    "periodo": "20224",
    "estrategia": "aleatorio estratificado",
    "estratos": ["cole_area_ubicacion", "cole_naturaleza"],
    "n_final": 4000
  },
  "auditoria": {
    "n_inicial": 0,
    "n_descartados_na": 0,
    "n_descartados_edad": 0,
    "n_final": 4000
  },
  "respuesta": {
    "variable": "punt_global",
    "media": 0.0, "sd": 0.0, "mediana": 0.0,
    "iqr": 0.0, "min": 0.0, "max": 0.0
  },
  "descriptivos_numericos": [
    { "variable": "edad_anios", "media": 0.0, "sd": 0.0, "mediana": 0.0, "iqr": 0.0, "min": 0.0, "max": 0.0 }
  ],
  "descriptivos_categoricos": [
    { "variable": "fami_estratovivienda",
      "niveles": [ { "nivel": "Estrato 1", "n": 0, "prop": 0.0 } ] }
  ],
  "hipotesis": [
    { "id": "H1", "enunciado": "Brecha urbano-rural en punt_global.", "signo_esperado": "+" }
  ],
  "asociacion": {
    "pearson":  [ { "par": "punt_global~edad_anios", "r": 0.0, "p": 0.0 } ],
    "spearman": [ { "par": "punt_global~edad_anios", "rho": 0.0, "p": 0.0 } ],
    "eta2":     [ { "factor": "fami_estratovivienda", "eta2": 0.0, "f": 0.0, "p": 0.0 } ],
    "t_wilcoxon": [ { "factor": "cole_naturaleza", "test": "t", "estadistico": 0.0, "p": 0.0 } ],
    "cramer_v": [ { "par": "fami_estratovivienda~cole_naturaleza", "v": 0.0 } ]
  },
  "figuras": [
    { "slug": "hist_punt_global", "pdf": "outputs/figuras/cap1/hist_punt_global.pdf",
      "png": "outputs/figuras/cap1/hist_punt_global.png", "caption": "..." }
  ],
  "tablas": [
    { "slug": "resumen_descriptivo", "tex": "outputs/tablas/cap1/resumen_descriptivo.tex" }
  ]
}
```

### 6.3 `cap2_metricas.json`
```json
{
  "meta": { "capitulo": 2, "...": "..." },
  "exogeneidad": {
    "lista_prohibidas": ["punt_matematicas","punt_lectura_critica","punt_c_naturales",
                         "punt_sociales_ciudadanas","punt_ingles","desemp_ingles"],
    "prohibidas_en_modelo": false
  },
  "predictores": ["fami_estratovivienda", "cole_naturaleza", "edad_anios", "..."],
  "respuesta_transformacion": "identidad",
  "modelo_final": {
    "formula": "punt_global ~ ...",
    "n": 4000, "k": 0, "p": 0,
    "r2": 0.0, "r2_adj": 0.0, "sigma": 0.0, "aic": 0.0, "bic": 0.0
  },
  "modelos_candidatos": [
    { "id": "M1_base", "formula": "punt_global ~ ...", "aic": 0.0, "bic": 0.0, "r2": 0.0, "r2_adj": 0.0 }
  ],
  "anova_global": { "sc_modelo": 0.0, "sc_res": 0.0, "sc_total": 0.0, "df_modelo": 0, "df_res": 0, "f0": 0.0, "p": 0.0 },
  "coeficientes": [
    { "termino": "(Intercept)", "estimador": 0.0, "ee": 0.0, "t": 0.0, "p": 0.0, "ic_inf": 0.0, "ic_sup": 0.0 }
  ],
  "efectos_marginales": [
    { "variable": "edad_anios", "ame": 0.0, "ee": 0.0, "p": 0.0 }
  ],
  "pruebas_f_parciales": [
    { "comparacion": "M1 vs M3", "f": 0.0, "df1": 0, "df2": 0, "p": 0.0 }
  ],
  "figuras": [ { "slug": "efecto_interaccion", "pdf": "...", "png": "..." } ],
  "tablas":  [ { "slug": "tabla_modelos", "tex": "outputs/tablas/cap2/tabla_modelos.tex" } ]
}
```

### 6.4 `cap3_metricas.json`
```json
{
  "meta": { "capitulo": 3, "...": "..." },
  "bondad_ajuste": { "r2": 0.0, "r2_adj": 0.0, "sigma2": 0.0, "sigma": 0.0, "aic": 0.0, "bic": 0.0 },
  "supuestos": {
    "media_cero":       { "t": 0.0, "df": 0, "p": 0.0, "media_res": 0.0, "cumple": true },
    "homocedasticidad": {
      "breusch_pagan": { "bp": 0.0, "df": 0, "p": 0.0 },
      "bartlett":      { "k2": 0.0, "df": 0, "p": 0.0 },
      "levene":        { "f": 0.0, "df1": 0, "df2": 0, "p": 0.0 },
      "cumple": true,
      "robustos_hc3": [ { "termino": "(Intercept)", "estimador": 0.0, "ee_hc3": 0.0, "t": 0.0, "p": 0.0 } ]
    },
    "normalidad": {
      "shapiro":          { "w": 0.0, "p": 0.0, "n_usado": 4000 },
      "ks":               { "d": 0.0, "p": 0.0 },
      "anderson_darling": { "a2": 0.0, "p": 0.0 },
      "jarque_bera":      { "jb": 0.0, "df": 2, "p": 0.0 },
      "cumple": true
    },
    "incorrelacion": { "durbin_watson": 0.0, "p": 0.0, "naturaleza": "corte transversal", "cumple": true },
    "multicolinealidad": {
      "vif": [ { "termino": "edad_anios", "vif": 0.0, "gvif": 0.0, "gvif_ajustado": 0.0 } ],
      "umbral_vif": 5, "umbral_gvif_ajustado": 2.2,
      "mctest_global": { "detalle": "..." },
      "cumple": true
    },
    "influencia": {
      "umbral_cook": 0.0, "n_cook_altos": 0,
      "umbral_leverage": 0.0, "n_leverage_altos": 0,
      "estabilidad_coeficientes": "sin cambios relevantes"
    }
  },
  "figuras": [ { "slug": "qqplot_residuales", "pdf": "...", "png": "..." } ],
  "tablas":  [ { "slug": "tabla_supuestos", "tex": "outputs/tablas/cap3/tabla_supuestos.tex" } ],
  "veredicto": "texto breve sobre validez de la inferencia"
}
```

### 6.5 `cap4_metricas.json`
```json
{
  "meta": { "capitulo": 4, "...": "..." },
  "nivel_confianza": 0.95,
  "transformacion_respuesta": "identidad",
  "perfiles": [
    { "id": "P1_vulnerabilidad",
      "descripcion": "Rural, oficial, estrato 1, sin internet/computador, madre primaria, hacinamiento alto, 18 años",
      "valores": { "cole_area_ubicacion": "RURAL", "cole_naturaleza": "OFICIAL",
                   "fami_estratovivienda": "Estrato 1", "edad_anios": 18 } }
  ],
  "intervalos": [
    { "perfil_id": "P1_vulnerabilidad",
      "fit": 0.0, "ic_inf": 0.0, "ic_sup": 0.0, "ip_inf": 0.0, "ip_sup": 0.0,
      "amplitud_ic": 0.0, "amplitud_ip": 0.0 }
  ],
  "figuras": [ { "slug": "forest_ic_ip", "pdf": "...", "png": "..." } ],
  "tablas":  [ { "slug": "intervalos_perfiles", "tex": "outputs/tablas/cap4/intervalos_perfiles.tex" } ]
}
```

---

## 7. Diseño LaTeX

- `main.tex` carga `config/preambulo.tex` (babel español es-tabla, booktabs,
  amsmath, graphicx, hyperref, listings/minted) y `config/estilos_codigo.tex`, luego
  `\input` de cada `capN_*/capN_*.tex` en orden.
- Código R se incrusta con `\lstinputlisting[language=R, linerange=...]{../R/0N_...R}`.
- Tablas con `\input{../outputs/tablas/capN/<slug>.tex}`.
- Figuras con `\includegraphics{../outputs/figuras/capN/<slug>.pdf}`.
- El agente LaTeX no escribe en `R/` ni en `outputs/`.

---

## 8. Verificación (soporte CLI)

- `make verify` comprueba existencia de los cuatro JSON y ausencia de warnings
  críticos en `latex/main.log`.
- Script de auditoría cruzada: compara cada cifra en prosa de los `.tex` contra los
  valores del JSON del mismo capítulo, aplicando el redondeo de §6.1.
- Hook `validar_artefactos.json`: al guardar un `.R`, chequeo de sintaxis y de R0.2
  (prohibición de sub-puntajes); al guardar un `.tex`, verificación de referencias y
  de que no se citen cifras ausentes de los JSON.
