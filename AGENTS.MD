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
   `outputs/resumenes/*.{txt,json}` o `outputs/tablas/**/*.{tex,csv}`.
6. Todo bloque de código R incluido en el documento LaTeX debe estar acompañado de
   (a) explicación técnica de qué hace el código y (b) interpretación estadística de
   su salida.
7. Idioma del informe y comentarios principales: Español académico formal.

## Separación estricta análisis vs. exportación

8. Los scripts entregables `R/01_analisis_descriptivo.R` … `R/04_uso_modelo.R`
   contienen **exclusivamente** análisis estadístico claro, idiomático y bien
   comentado (objetivo: **100–220 líneas** cada uno). Inician cargando librerías y
   `source("R/utils_exportacion.R")`.
9. Toda la lógica auxiliar (temas largos de ggplot2, guardado PDF/PNG, formateo
   booktabs `.tex`/`.csv`, escritura de `outputs/resumenes/*.txt`) vive en
   `R/utils_exportacion.R`. Los scripts de análisis solo invocan esas funciones en
   una sección final corta `# Exportación de salidas` (una llamada por artefacto).
10. **Estructura única de salidas:** usar únicamente
    `outputs/tablas/cap01`…`cap04` y `outputs/figuras/cap01`…`cap04`.
    Prohibidas carpetas espejo `cap1/`, `cap2/`, etc. Omitir `.json` de métricas
    innecesarios; la fuente narrativa reproducible son los `.txt` en
    `outputs/resumenes/` y las tablas `.tex`/`.csv`.

## Dos reglas duras (resumen inequívoco)

> **REGLA A — Exogeneidad estricta.** NINGUNA variable explicativa del modelo puede
> provenir de los puntajes o niveles de desempeño de la prueba Saber 11. Quedan
> prohibidas como predictoras, y como insumo de cualquier variable derivada:
> `punt_matematicas`, `punt_lectura_critica`, `punt_c_naturales`,
> `punt_sociales_ciudadanas`, `punt_ingles`, `desemp_ingles`.
> Solo se admiten covariables exógenas al examen (socioeconómicas, del hogar, del
> establecimiento y demográficas). `punt_global` es únicamente la variable respuesta.

> **REGLA B — Cero alucinaciones en LaTeX.** El documento en LaTeX SOLO puede citar
> cifras guardadas en `outputs/` (`outputs/resumenes/*.{txt,json}` o
> `outputs/tablas/**/*.{tex,csv}`). Ninguna cifra en prosa puede escribirse a mano ni
> calcularse dentro del `.tex`: toda cifra debe trazarse a un valor existente en
> `outputs/`. El agente LaTeX no escribe en `R/` ni en `outputs/`.

Estas dos reglas son de cumplimiento obligatorio para Kiro, Cursor y OpenCode, y se
auditan en la Fase 5 (`requirements.md §R0.2`, §R0.5 y §R6).
