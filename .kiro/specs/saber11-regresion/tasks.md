# Tareas — MRLM Saber 11 (Colombia)

Plan de implementación dividido por **agente responsable**: Agente R (análisis en R,
escribe en `R/`, `data/`, `outputs/`), Agente LaTeX (redacción, escribe en `latex/`)
y Agente Verificación CLI (ejecución, compilación y auditoría).

Convención:
- `[ ]` tarea pendiente. Cada tarea cita los requisitos que satisface (`→ R...`).
- Las tareas respetan la **regla de oro de concurrencia**: ningún par de agentes
  edita la misma carpeta a la vez; se avanza por fases secuenciales por capítulo.
- Un capítulo LaTeX solo empieza cuando el Agente CLI verificó los `outputs/` del R
  correspondiente.

---

## Fase 0 — Andamiaje (Agente R prepara infraestructura compartida)

- [ ] 0.1 Crear estructura de carpetas de `design.md §4` (`R/`, `data/{raw,processed}`,
  `outputs/{figuras,tablas,modelos,resumenes}/cap1..4`, `latex/...`). → R0.8
- [ ] 0.2 Crear `Makefile` con `r_all`, `pdf`, `verify`, `all` (plantilla del plan §8.4).
  → R5.1, R5.2, R5.4
- [ ] 0.3 Añadir `.gitignore` para `data/raw/*.rds` grandes y artefactos de LaTeX.
- [ ] 0.4 Confirmar paquetes R disponibles (§5 de design); documentar instalación.

---

## Fase 1 — Capítulo 1: Análisis descriptivo

### Agente R
- [ ] 1R.1 `R/00_descarga_y_limpieza.R`: ingesta vía API Socrata de `kgxf-xxbe`,
  filtro por periodo Calendario A reciente y `estu_estadoinvestigacion='PUBLICAR'`,
  derivar `edad_anios`, `indice_hacinamiento`, `indice_activos`, factorizar
  ordinales, muestreo aleatorio estratificado `set.seed(2026)` a `n∈[3000,4500]`.
  Guardar `data/processed/saber11_limpio.rds`. → R0.1, R0.3, R0.4, R0.9, R1.1
- [ ] 1R.2 `R/01_analisis_descriptivo.R`: auditoría de limpieza (conteos),
  descriptivos univariados, exportar `outputs/tablas/cap1/resumen_descriptivo.tex`.
  → R1.1, R1.2
- [ ] 1R.3 Definir ≥5 hipótesis sustantivas en el script y serializarlas. → R1.3
- [ ] 1R.4 Gráficas `ggplot2` (histograma/densidad, boxplots, dispersión suavizada,
  interacción) a `outputs/figuras/cap1/` (PDF + PNG). → R1.4
- [ ] 1R.5 Asociaciones: Pearson/Spearman, η² (ANOVA), t/Wilcoxon, V de Cramér. → R1.5
- [ ] 1R.6 Escribir `outputs/resumenes/cap1_metricas.json` según `design.md §6.2`.
  → R0.5, R1.1–R1.5

### Agente Verificación CLI
- [ ] 1V.1 Ejecutar en limpio `Rscript R/00...` y `R/01...`; confirmar sin errores.
  → R5.4
- [ ] 1V.2 Verificar existencia de figuras/tablas/JSON del cap1 y que
  `cap1_metricas.json.muestra.n_final ∈ [3000,4500]`. → R0.9, R5.1

### Agente LaTeX (solo tras 1V.2)
- [ ] 1L.1 `config/preambulo.tex` y `config/estilos_codigo.tex` (babel es-tabla,
  booktabs, amsmath, graphicx, hyperref, listings). → R0.7
- [ ] 1L.2 `latex/cap1_descriptivo/cap1_descriptivo.tex`: introducción del problema,
  tabla formal de variables (definición, unidad, escala, fuente ICFES), hipótesis
  formales. → R1.2, R1.3
- [ ] 1L.3 Incrustar código de `R/01...` con `\lstinputlisting` + explicación +
  interpretación; incluir figuras y `\input` de tablas; citar solo cifras del JSON.
  → R0.5, R0.6, R1.6

---

## Fase 2 — Capítulo 2: Ajuste del modelo

### Agente R
- [ ] 2R.1 `R/02_ajuste_modelo.R`: cargar `saber11_limpio.rds`; formular MRLM (MCO).
  → R2.1
- [ ] 2R.2 Construcción secuencial: M1 base aditivo; M2 funcional (`I(edad^2)`,
  comparación lineal vs log-lineal con misma-respuesta para AIC); M3 interacciones
  socioeducativas; M4 selección `step()` AIC/BIC + `anova()` F parciales. → R2.2
- [ ] 2R.3 **Guardia de exogeneidad (R0.2):** aserción que falla si algún término del
  modelo coincide con la lista de sub-puntajes/desempeño; registrar resultado en
  `exogeneidad`. → R0.2, R2.6
- [ ] 2R.4 Inferencia: ANOVA global, pruebas t, `confint(0.95)`; si hay cuadrático o
  interacciones, `margins` + gráfico de efectos. → R2.3
- [ ] 2R.5 Guardar `outputs/modelos/modelo_final.rds` y `modelos_candidatos.rds`;
  exportar `outputs/tablas/cap2/tabla_modelos.tex` (modelsummary booktabs). → R2.4
- [ ] 2R.6 Escribir `outputs/resumenes/cap2_metricas.json` según `design.md §6.3`.
  → R0.5, R2.2–R2.6

### Agente Verificación CLI
- [ ] 2V.1 Ejecutar `Rscript R/02...`; confirmar creación de `.rds`, tabla y JSON.
  → R5.4
- [ ] 2V.2 Auditoría R0.2: `grep` de sub-puntajes a la derecha de `~` en `R/02...` sin
  coincidencias y `cap2_metricas.json.exogeneidad.prohibidas_en_modelo == false`.
  → R0.2

### Agente LaTeX (solo tras 2V.2)
- [ ] 2L.1 `latex/cap2_ajuste/cap2_ajuste.tex`: tabla comparativa de modelos, ecuación
  explícita del modelo final, código `R/02...` incrustado con explicación. → R2.2, R2.5
- [ ] 2L.2 Interpretaciones no triviales (intercepto, *ceteris paribus*, efectos
  condicionales por interacción, cambios simultáneos). Solo cifras del JSON. → R2.5, R0.5

---

## Fase 3 — Capítulo 3: Validación

### Agente R
- [ ] 3R.1 `R/03_validacion_modelo.R`: cargar `modelo_final.rds`; bondad de ajuste
  (R², R²_adj, σ̂², σ̂, AIC, BIC) vs. candidatos. → R3.1
- [ ] 3R.2 Residuales: vs. ajustados, vs. cada predictor, vs. ≥1 variable descartada.
  → R3.2
- [ ] 3R.3 Media cero (`t.test`); homocedasticidad (gráficos, BP, Bartlett, Levene; si
  rechaza, HC3 robustos). → R3.2
- [ ] 3R.4 Incorrelación (DW + justificación corte transversal); normalidad
  (histograma, QQ y las 4 pruebas, con guardia `length(res)<=5000` antes de Shapiro).
  → R3.2, R3.3
- [ ] 3R.5 Multicolinealidad (VIF/GVIF, `mctest`); influencia (leverage, estudentizados,
  Cook; estabilidad con/sin influyentes). → R3.2
- [ ] 3R.6 Figuras a `outputs/figuras/cap3/`, `outputs/tablas/cap3/tabla_supuestos.tex`
  y `outputs/resumenes/cap3_metricas.json` según `design.md §6.4`. → R0.5, R3.1, R3.2

### Agente Verificación CLI
- [ ] 3V.1 Ejecutar `Rscript R/03...`; confirmar JSON con todos los bloques de
  `supuestos` y figuras de diagnóstico. → R5.1, R5.4
- [ ] 3V.2 Si algún supuesto se rechaza severamente, señalar bucle controlado a Fase 2.

### Agente LaTeX (solo tras 3V.1)
- [ ] 3L.1 `latex/cap3_validacion/cap3_validacion.tex`: resumen de bondad de ajuste;
  cada supuesto con su código, gráfico/tabla e interpretación; veredicto final de
  validez. Solo cifras del JSON. → R3.4, R0.5, R0.6

---

## Fase 4 — Capítulo 4: Uso del modelo

### Agente R
- [ ] 4R.1 `R/04_uso_modelo.R`: cargar `modelo_final.rds`; construir 4–6 perfiles `x0`
  dentro de rango (vulnerabilidad, típico, intervención rural, ventaja alta). → R4.1
- [ ] 4R.2 `predict()` IC 95% e IP 95% por perfil; si log-lineal, re-transformar y
  aclarar. → R4.2
- [ ] 4R.3 Gráfico forest/interval (punto + IC + IP) a `outputs/figuras/cap4/`;
  `outputs/tablas/cap4/intervalos_perfiles.tex`. → R4.3
- [ ] 4R.4 Escribir `outputs/resumenes/cap4_metricas.json` según `design.md §6.5`;
  verificar `amplitud_ip >= amplitud_ic` por perfil. → R0.5, R4.2, R4.3

### Agente Verificación CLI
- [ ] 4V.1 Ejecutar pipeline completo `make r_all`; confirmar los cuatro JSON. → R5.1, R5.4
- [ ] 4V.2 Chequear `amplitud_ip >= amplitud_ic` en `cap4_metricas.json`. → R4.2

### Agente LaTeX (solo tras 4V.1)
- [ ] 4L.1 `latex/cap4_uso/cap4_uso.tex`: diferencia conceptual/matemática IC vs IP,
  código incrustado, interpretación de amplitudes por perfil, conclusiones y
  limitaciones. Solo cifras del JSON. → R4.4, R0.5, R0.6
- [ ] 4L.2 `latex/main.tex` ensambla preámbulo + 4 capítulos + bibliografía;
  `bibliografia/referencias.bib` con ICFES, Datos Abiertos y textos de regresión. → R0.8

---

## Fase 5 — Auditoría final (Agente Verificación CLI + QA Kiro)

- [ ] 5V.1 `make pdf`: compilar `latex/main.tex` con `latexmk -pdf
  -interaction=nonstopmode -file-line-error`. → R5.2
- [ ] 5V.2 `make verify`: existencia de JSON y sin `Reference undefined` / `Emergency
  stop` en `main.log`. → R5.1, R5.2
- [ ] 5V.3 Script de auditoría cruzada: cada cifra en prosa `.tex` coincide con el JSON
  del capítulo (redondeo de `design.md §6.1`); 0 discrepancias. → R0.5, R5.3
- [ ] 5V.4 `make all` desde estado limpio reproduce todo el pipeline. → R5.4
- [ ] 5QA.1 Revisar checklist de aceptación de `requirements.md §R6` ítem por ítem.
- [ ] 5QA.2 Confirmar R0.2 en el PDF final: ningún sub-puntaje aparece como predictor
  en tablas de coeficientes ni en el texto. → R0.2

---

## Dependencias entre fases

```text
Fase 0 ─► Fase 1 (R → V → LaTeX) ─► Fase 2 ─► Fase 3 ─► Fase 4 ─► Fase 5
                                        ▲          │
                                        └──────────┘  (bucle si 3V.2 detecta
                                                       violación grave de supuestos)
```

Un capítulo LaTeX nunca empieza antes de que su verificación CLI pase. El bucle 3→2
solo se activa ante un fallo severo de supuestos documentado en `cap3_metricas.json`.
