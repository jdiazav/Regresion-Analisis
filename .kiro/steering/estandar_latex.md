---
inclusion: fileMatch
fileMatchPattern: 'latex/**/*.tex'
---

# Estándar de redacción LaTeX

## Regla dura aplicable
- **Cero alucinaciones:** toda cifra en prosa debe provenir de
  `outputs/resumenes/capX_metricas.json` o de las tablas en `outputs/tablas/capX/`.
  Prohibido escribir números a mano o calcularlos en el documento.
- No modificar archivos de `R/` ni de `outputs/`.

## Convenciones
- Compilar en UTF-8 con `\usepackage[spanish,es-tabla]{babel}`, sin errores
  (`latexmk`/`pdflatex`).
- Incrustar el código real de R con `\lstinputlisting[language=R, linerange=...]`
  apuntando a `../R/0N_...R` (nunca copiar código a mano).
- Incluir tablas con `\input{../outputs/tablas/capX/<slug>.tex}` y figuras con
  `\includegraphics{../outputs/figuras/capX/<slug>.pdf}`.
- Cada bloque de código va seguido de explicación técnica e interpretación.
- Notación consistente: `\hat{\beta}_j`, `\hat{y}_i`, `r_i`, `R^2_{\text{adj}}`,
  `\hat{\sigma}^2`, `H_0`, `H_a`.
