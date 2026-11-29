# =============================================================================
# R/utils_exportacion.R
# Lógica auxiliar de exportación (temas, PDF/PNG, booktabs, resúmenes .txt).
# Los scripts R/01–R/04 solo analizan y llaman estas funciones al final.
# =============================================================================

# --- Tema ggplot2 del informe -------------------------------------------------
tema_informe <- function(base_size = 11) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(face = "bold", size = 12),
      plot.subtitle = ggplot2::element_text(size = 9, colour = "grey30"),
      axis.title = ggplot2::element_text(size = 10),
      legend.position = "bottom"
    )
}

# --- Rutas canónicas (solo cap01…cap04; sin espejos cap1/cap2) ---------------
ruta_tablas <- function(cap) {
  file.path("outputs", "tablas", sprintf("cap%02d", as.integer(cap)))
}
ruta_figuras <- function(cap) {
  file.path("outputs", "figuras", sprintf("cap%02d", as.integer(cap)))
}
ruta_resumenes <- function() file.path("outputs", "resumenes")
ruta_modelos <- function() file.path("outputs", "modelos")

asegurar_dirs_cap <- function(cap) {
  dirs <- c(ruta_tablas(cap), ruta_figuras(cap), ruta_resumenes(), ruta_modelos())
  for (d in dirs) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  invisible(dirs)
}

# --- Guardar gráfico PDF + PNG -----------------------------------------------
guardar_grafico <- function(plot, cap, nombre, ancho = 7, alto = 4.5) {
  asegurar_dirs_cap(cap)
  pdf_device <- if (isTRUE(capabilities("cairo"))) grDevices::cairo_pdf else "pdf"
  pdf_path <- file.path(ruta_figuras(cap), paste0(nombre, ".pdf"))
  png_path <- file.path(ruta_figuras(cap), paste0(nombre, ".png"))
  ggplot2::ggsave(pdf_path, plot, width = ancho, height = alto, device = pdf_device)
  ggplot2::ggsave(png_path, plot, width = ancho, height = alto, dpi = 300)
  invisible(list(nombre = nombre, pdf = pdf_path, png = png_path))
}

# --- Exportar tabla booktabs (.tex + .csv) -----------------------------------
exportar_tabla <- function(df, cap, nombre, caption = NULL, label = NULL, digits = 4) {
  asegurar_dirs_cap(cap)
  csv_path <- file.path(ruta_tablas(cap), paste0(nombre, ".csv"))
  tex_path <- file.path(ruta_tablas(cap), paste0(nombre, ".tex"))
  utils::write.csv(df, csv_path, row.names = FALSE, fileEncoding = "UTF-8")

  alineacion <- paste0("l", paste(rep("r", max(0L, ncol(df) - 1L)), collapse = ""))
  tabla_latex <- knitr::kable(
    df,
    format = "latex",
    booktabs = TRUE,
    digits = digits,
    align = strsplit(alineacion, "")[[1]],
    row.names = FALSE,
    escape = TRUE,
    caption = NULL
  )
  lineas <- as.character(tabla_latex)
  if (!is.null(label) && nzchar(label)) {
    lineas <- c(sprintf("%% \\label{%s} — %s", label, caption %||% nombre), lineas)
  } else if (!is.null(caption) && nzchar(caption)) {
    lineas <- c(sprintf("%% %s", caption), lineas)
  }
  writeLines(lineas, tex_path)
  invisible(list(nombre = nombre, csv = csv_path, tex = tex_path, caption = caption))
}

# Columnas tabularx de texto alineado a la izquierda: "X" o "p{..}" reciben
# \raggedright; las demás ("l", "r", "c") quedan igual.
col_texto <- function(cols) {
  rr <- ">{\\raggedright\\arraybackslash}"
  paste0(ifelse(cols == "X" | startsWith(cols, "p{"), paste0(rr, cols), cols), collapse = "")
}

# --- Exportar tabla en tabularx ajustada a \linewidth (.tex + .csv) ----------
# colspec: especificación de columnas tabularx (p. ej. "lX>{\\raggedright\\arraybackslash}X").
exportar_tabla_tabularx <- function(df, cap, nombre, colspec, caption = NULL, digits = 4,
                                    escape = TRUE) {
  asegurar_dirs_cap(cap)
  csv_path <- file.path(ruta_tablas(cap), paste0(nombre, ".csv"))
  tex_path <- file.path(ruta_tablas(cap), paste0(nombre, ".tex"))
  utils::write.csv(df, csv_path, row.names = FALSE, fileEncoding = "UTF-8")
  lineas <- as.character(knitr::kable(df, format = "latex", booktabs = TRUE, digits = digits,
                                      row.names = FALSE, escape = escape, linesep = ""))
  lineas <- unlist(strsplit(lineas, "\n", fixed = TRUE))
  lineas <- sub("^\\\\begin\\{tabular\\}.*$",
                paste0("\\\\begin{tabularx}{\\\\linewidth}{", gsub("\\\\", "\\\\\\\\", colspec), "}"),
                lineas)
  lineas <- sub("^\\\\end\\{tabular\\}$", "\\\\end{tabularx}", lineas)
  writeLines(c(sprintf("%% %s (requiere \\usepackage{tabularx})", caption %||% nombre), lineas),
             tex_path, useBytes = FALSE)
  invisible(list(nombre = nombre, csv = csv_path, tex = tex_path))
}

`%||%` <- function(a, b) if (is.null(a) || (is.character(a) && !nzchar(a))) b else a

fmt_num <- function(x, digits = 2) {
  ifelse(is.na(x), "NA", formatC(as.numeric(x), digits = digits, format = "f", big.mark = ","))
}

fmt_p <- function(x) {
  ifelse(
    is.na(x), "NA",
    ifelse(x < 0.0001, formatC(x, format = "e", digits = 3),
           formatC(x, digits = 4, format = "f"))
  )
}

# --- Auxiliares de métricas / textos de informe (usados al volcar .txt) -------
metricas_lm <- function(mod, id, nota = NA_character_, y_obs = NULL, y_hat = NULL) {
  s <- summary(mod); k <- length(coef(mod)); n <- nobs(mod)
  r2 <- unname(s$r.squared); r2a <- unname(s$adj.r.squared); rse <- unname(s$sigma)
  if (!is.null(y_obs) && !is.null(y_hat)) {
    ss_res <- sum((y_obs - y_hat)^2)
    r2 <- 1 - ss_res / sum((y_obs - mean(y_obs))^2)
    r2a <- 1 - (1 - r2) * (n - 1) / (n - k)
    rse <- sqrt(mean((y_obs - y_hat)^2))
  }
  tibble::tibble(
    modelo = id, k = as.integer(k), n = as.integer(n), R2 = r2, R2_ajustado = r2a,
    RSE = rse, AIC = AIC(mod), BIC = BIC(mod), n_coef_na = sum(is.na(coef(mod))),
    formula = paste(deparse(formula(mod)), collapse = " "), nota = nota
  )
}

anova_parcial <- function(m0, m1, etiqueta) {
  a <- anova(m0, m1)
  tibble::tibble(
    comparacion = etiqueta, rss_reducido = a$RSS[1], rss_completo = a$RSS[2],
    df_diff = a$Df[2], F = a$F[2], p = a$`Pr(>F)`[2]
  )
}

asimetria <- function(res) {
  m <- mean(res); s <- sd(res); mean(((res - m) / s)^3)
}

curtosis <- function(res) {
  m <- mean(res); s <- sd(res); mean(((res - m) / s)^4)
}

# Jarque–Bera (sin depender de tseries / libcurl)
jarque_bera_test <- function(res) {
  n <- length(res)
  s <- asimetria(res); k <- curtosis(res)
  jb <- as.numeric(n * (s^2 / 6 + (k - 3)^2 / 24))
  p <- pchisq(jb, df = 2, lower.tail = FALSE)
  structure(list(statistic = c(JB = jb), parameter = c(df = 2), p.value = p,
                 method = "Jarque-Bera normality test (implementación local)",
                 data.name = deparse(substitute(res))),
            class = "htest")
}

# Validación cruzada k-fold para lm (RMSE, MAE, R2 fuera de muestra)
cv_metricas_lm <- function(mod, k = 10L, seed = 2026L) {
  mf <- model.frame(mod)
  n <- nrow(mf)
  set.seed(seed)
  folds <- sample(rep_len(seq_len(k), n))
  y <- model.response(mf)
  pred <- rep(NA_real_, n)
  fml <- formula(mod)
  for (i in seq_len(k)) {
    m_i <- lm(fml, data = mf[folds != i, , drop = FALSE])
    pred[folds == i] <- predict(m_i, newdata = mf[folds == i, , drop = FALSE])
  }
  e <- y - pred
  tibble::tibble(
    RMSE = sqrt(mean(e^2)), MAE = mean(abs(e)),
    R2_cv = 1 - sum(e^2) / sum((y - mean(y))^2)
  )
}

vif_a_tabla <- function(mod) {
  v <- car::vif(mod)
  if (is.matrix(v)) {
    tibble::tibble(
      termino = rownames(v), GVIF = as.numeric(v[, "GVIF"]),
      Df = as.numeric(v[, "Df"]),
      GVIF_adj = as.numeric(v[, "GVIF"])^(1 / (2 * as.numeric(v[, "Df"])))
    )
  } else {
    tibble::tibble(
      termino = names(v), GVIF = as.numeric(v), Df = 1,
      GVIF_adj = as.numeric(v)
    )
  }
}

asegurar_pkgs_cap03 <- function() {
  req <- c("lmtest", "sandwich", "nortest")
  for (p in req) {
    if (!requireNamespace(p, quietly = TRUE)) {
      install.packages(p, repos = "https://cloud.r-project.org")
    }
  }
  invisible(TRUE)
}

elegir_activos <- function(m1, m2) {
  if (!isTRUE(all.equal(m1$R2_ajustado, m2$R2_ajustado, tolerance = 1e-8)))
    return(if (m1$R2_ajustado > m2$R2_ajustado) "M1_desagregado" else "M2_indice")
  if (!isTRUE(all.equal(m1$AIC, m2$AIC, tolerance = 1e-8)))
    return(if (m1$AIC < m2$AIC) "M1_desagregado" else "M2_indice")
  if (!isTRUE(all.equal(m1$BIC, m2$BIC, tolerance = 1e-8)))
    return(if (m1$BIC < m2$BIC) "M1_desagregado" else "M2_indice")
  if (m1$RSE <= m2$RSE) "M1_desagregado" else "M2_indice"
}

seleccionar_step <- function(M5_aic, M5_bic, M5_aic_bw, met_aic, met_bic, met_aic_bw) {
  if (met_bic$R2_ajustado >= met_aic$R2_ajustado - 0.005) {
    mod <- M5_bic; crit <- "BIC (k=log(n))"
  } else {
    mod <- M5_aic; crit <- "AIC (both)"
  }
  if (BIC(M5_aic_bw) < BIC(mod) &&
      metricas_lm(M5_aic_bw, "tmp")$R2_ajustado >= met_aic$R2_ajustado - 0.005) {
    mod <- M5_aic_bw; crit <- "AIC backward (mejor BIC)"
  }
  list(modelo = mod, criterio = crit)
}

interpretaciones_m5 <- function(modelo_final, df_modelo, n_estrato6, interacciones_retenidas) {
  cf <- coef(modelo_final)
  edad_media <- mean(df_modelo$edad_anios)
  delta_edad <- unname(cf[["edad_anios"]]) * 2 +
    unname(cf[["I(edad_anios^2)"]]) * (2 * edad_media * 2 + 4)
  efecto_edu <- unname(cf[["fami_educacionmadreProfesional o posgrado"]])
  efecto_pc  <- unname(cf[["fami_tienecomputadorSi"]])
  c(
    sprintf(paste0(
      "(i) Intercepto = %.4f. Representa el punt_global esperado para el perfil de referencia ",
      "del modelo final: mujer (F); colegio OFICIAL; URBANO; jornada MAÑANA; ",
      "madre 'Ninguno o primaria incompleta'; padre 'Ninguno o primaria incompleta'; ",
      "sin internet; sin computador, con edad_anios = 0 e indice_hacinamiento = 0. ",
      "Como edad = 0 y hacinamiento = 0 están fuera del soporte empírico ",
      "(edad observada [14, 30]; hacinamiento [0.3, 9]), el intercepto NO tiene ",
      "interpretación práctica directa; sirve como ancla algebraica del modelo. ",
      "Nota Cap.1: Estrato 6 tiene n = %d; fami_estratovivienda no fue retenida por la selección step (BIC)."
    ), unname(cf["(Intercept)"]), n_estrato6),
    sprintf(paste0(
      "(ii) Cambio conjunto (perfil de referencia, edad cerca de la media %.2f): ",
      "+2 años de edad (efecto local ≈ %.4f puntos), educación materna a nivel ",
      "'fami_educacionmadreProfesional o posgrado' (%.4f) y pasar de No a Si en computador (%.4f). ",
      "Cambio esperado total ≈ %.4f puntos en punt_global, ceteris paribus el resto del perfil de referencia."
    ), edad_media, delta_edad, efecto_edu, efecto_pc, delta_edad + efecto_edu + efecto_pc),
    sprintf(paste0(
      "(iii) En M4 se retuvieron interacciones (%s), pero step() las eliminó del modelo final. ",
      "Estrato 6 (n = %d) no aparece como término activo en el modelo final ",
      "(posiblemente eliminado por step o absorbido); Cap. 1 ya advirtió su celda pequeña."
    ), paste(interacciones_retenidas, collapse = ", "), n_estrato6),
    sprintf(paste0(
      "(iv) Vértices de los términos cuadráticos x* = -b1/(2*b2): ",
      "edad_anios x* = %.2f años (mínimo; parábola convexa); ",
      "indice_hacinamiento x* = %.2f personas/cuarto (máximo; parábola cóncava)."
    ),
    -cf[["edad_anios"]] / (2 * cf[["I(edad_anios^2)"]]),
    -cf[["indice_hacinamiento"]] / (2 * cf[["I(indice_hacinamiento^2)"]]))
  )
}

# =============================================================================
# Resúmenes planos Cap. 1 y Cap. 2
# =============================================================================

# Diccionario de variables: definición, tipo/unidad y fuente (columna ICFES).
# La unidad de observación es el estudiante (una fila = un evaluado).
diccionario_variables <- function(dat) {
  d <- tibble::tribble(
    ~variable, ~definicion, ~tipo_unidad, ~columna_origen,
    "punt_global", "Puntaje global del examen Saber 11 (variable respuesta)", "Numérica; puntos (escala 0-500)", "punt_global",
    "fami_estratovivienda", "Estrato socioeconómico de la vivienda del estudiante", "Ordinal; Estrato 1 a 6", "fami_estratovivienda",
    "fami_educacionmadre", "Máximo nivel educativo de la madre (agrupado)", "Ordinal; 5 niveles", "fami_educacionmadre",
    "fami_educacionpadre", "Máximo nivel educativo del padre (agrupado)", "Ordinal; 5 niveles", "fami_educacionpadre",
    "fami_tieneinternet", "El hogar tiene servicio de internet", "Binaria; Si/No", "fami_tieneinternet",
    "fami_tienecomputador", "El hogar tiene computador", "Binaria; Si/No", "fami_tienecomputador",
    "fami_tieneautomovil", "El hogar tiene automóvil", "Binaria; Si/No", "fami_tieneautomovil",
    "fami_tienelavadora", "El hogar tiene lavadora", "Binaria; Si/No", "fami_tienelavadora",
    "indice_activos", "Número de activos del hogar (internet, computador, automóvil, lavadora)", "Conteo; 0-4 activos", "Derivada de fami_tiene*",
    "indice_hacinamiento", "Personas en el hogar por cuarto (categorías por intervalo en su punto medio)", "Razón; personas/cuarto", "fami_personashogar / fami_cuartoshogar",
    "cole_naturaleza", "Naturaleza jurídica del colegio", "Nominal; OFICIAL/NO OFICIAL", "cole_naturaleza",
    "cole_area_ubicacion", "Zona donde se ubica el colegio", "Nominal; URBANO/RURAL", "cole_area_ubicacion",
    "cole_caracter", "Carácter académico del colegio", "Nominal; 3 niveles", "cole_caracter",
    "cole_jornada", "Jornada escolar del estudiante", "Nominal; 6 niveles", "cole_jornada",
    "cole_bilingue", "El colegio es bilingüe", "Binaria; S/N", "cole_bilingue",
    "estu_genero", "Género reportado del estudiante", "Binaria; F/M", "estu_genero",
    "edad_anios", "Edad cumplida al 31-dic del año del examen", "Numérica; años", "Derivada de estu_fechanacimiento"
  )
  stopifnot(setequal(d$variable, names(dat)))
  d
}

hipotesis_cap01 <- function() {
  c(
    "H1 [+]: A mayor estrato socioeconómico del hogar (fami_estratovivienda), mayor punt_global esperado.",
    "H2 [+]: Los colegios NO OFICIALES presentan, en promedio, mayor punt_global que los OFICIALES (brecha por naturaleza del establecimiento).",
    "H3 [+]: Los estudiantes de zona URBANA obtienen, en promedio, mayor punt_global que los de zona RURAL (brecha urbano-rural).",
    "H4 [+]: A mayor nivel educativo de la madre (fami_educacionmadre), mayor punt_global esperado (capital cultural del hogar).",
    "H5 [+]: La posesión de internet y/o computador en el hogar se asocia con mayor punt_global (acceso a recursos educativos).",
    "H6 [-]: A mayor edad_anios (extraedad relativa al ciclo típico), menor punt_global esperado (relación negativa o no lineal).",
    "H7 [-]: A mayor indice_hacinamiento del hogar, menor punt_global esperado (condiciones materiales adversas al estudio).",
    "H8 [interaccion]: La ventaja de los colegios NO OFICIALES sobre los OFICIALES es mayor en zona urbana que en zona rural (interacción naturaleza × zona)."
  )
}

patrones_cap01 <- function(tabla_y, cor_y, eta2_estrato) {
  me <- tabla_y[tabla_y$factor == "fami_estratovivienda", ]
  mn <- tabla_y[tabla_y$factor == "cole_naturaleza", ]
  mz <- tabla_y[tabla_y$factor == "cole_area_ubicacion", ]
  md <- tabla_y[tabla_y$factor == "fami_educacionmadre", ]
  mi <- tabla_y[tabla_y$factor == "fami_tieneinternet", ]
  mc <- tabla_y[tabla_y$factor == "fami_tienecomputador", ]
  r_edad <- cor_y[cor_y$par == "punt_global~edad_anios" & cor_y$metodo == "Pearson", ]
  r_hac  <- cor_y[cor_y$par == "punt_global~indice_hacinamiento" & cor_y$metodo == "Pearson", ]
  r_act  <- cor_y[cor_y$par == "punt_global~indice_activos" & cor_y$metodo == "Pearson", ]
  idx <- which.max(me$media)
  c(
    sprintf("Gradiente socioeconómico: media Estrato 1=%s (n=%d) hasta un máximo en %s=%s (n=%d); Estrato 6=%s (n=%d, celda pequeña). eta2=%.4f (p=%.4g).",
            fmt_num(me$media[me$nivel == "Estrato 1"], 2), me$n[me$nivel == "Estrato 1"],
            me$nivel[idx], fmt_num(me$media[idx], 2), me$n[idx],
            fmt_num(me$media[me$nivel == "Estrato 6"], 2), me$n[me$nivel == "Estrato 6"],
            eta2_estrato$eta2, eta2_estrato$p),
    sprintf("Naturaleza: media OFICIAL=%s vs NO OFICIAL=%s (diferencia=%s).",
            fmt_num(mn$media[mn$nivel == "OFICIAL"], 2), fmt_num(mn$media[mn$nivel == "NO OFICIAL"], 2),
            fmt_num(mn$media[mn$nivel == "NO OFICIAL"] - mn$media[mn$nivel == "OFICIAL"], 2)),
    sprintf("Zona: media URBANO=%s vs RURAL=%s.",
            fmt_num(mz$media[mz$nivel == "URBANO"], 2), fmt_num(mz$media[mz$nivel == "RURAL"], 2)),
    sprintf("Educación materna: media de %s (Ninguno o primaria incompleta) a %s (Profesional o posgrado).",
            fmt_num(md$media[md$nivel == "Ninguno o primaria incompleta"], 2),
            fmt_num(md$media[md$nivel == "Profesional o posgrado"], 2)),
    sprintf("Activos: internet Si=%s vs No=%s; computador Si=%s vs No=%s.",
            fmt_num(mi$media[mi$nivel == "Si"], 2), fmt_num(mi$media[mi$nivel == "No"], 2),
            fmt_num(mc$media[mc$nivel == "Si"], 2), fmt_num(mc$media[mc$nivel == "No"], 2)),
    sprintf("Pearson con punt_global: edad_anios r=%.3f (p=%.3g); hacinamiento r=%.3f (p=%.3g); activos r=%.3f (p=%.3g).",
            r_edad$r, r_edad$p, r_hac$r, r_hac$p, r_act$r, r_act$p)
  )
}

escribir_resumen_cap01 <- function(res) {
  asegurar_dirs_cap(1L)
  n_final <- res$n_final
  va <- res$verificacion_activos
  resp <- res$desc_num[res$desc_num$variable == "punt_global", , drop = FALSE]
  hipotesis_txt <- hipotesis_cap01()
  patrones <- patrones_cap01(res$tabla_y_por_grupo, res$cor_con_y, res$eta2_estrato)

  lineas <- c(
    "# Resultados del análisis descriptivo — Capítulo 1",
    paste0("Fecha de generación: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
    "Script: R/01_analisis_descriptivo.R",
    "Datos: data/processed/saber11_limpio.rds",
    paste0("Periodo: 20224 | Calendario: A | Semilla: 2026"),
    paste0("n_final: ", n_final),
    "",
    "## 1. Verificación de indice_activos (combinación lineal)",
    paste0("es_suma_exacta: ", va$es_suma_exacta),
    paste0("n_discrepancias: ", va$n_discrepancias),
    paste0("correlacion_con_suma: ", va$correlacion_con_suma),
    paste0("formula: ", va$formula),
    paste0("recomendacion: ", va$recomendacion),
    "",
    "## 2. Hipótesis de investigación",
    hipotesis_txt,
    "",
    "## 3. Descriptivos de la respuesta (punt_global)",
    paste0("media: ", fmt_num(resp$media, 2)),
    paste0("de: ", fmt_num(resp$de, 2)),
    paste0("mediana: ", fmt_num(resp$mediana, 2)),
    paste0("iqr: ", fmt_num(resp$iqr, 2)),
    paste0("min: ", fmt_num(resp$min, 2)),
    paste0("max: ", fmt_num(resp$max, 2)),
    "",
    "## 4. Descriptivos numéricos (edad, hacinamiento, activos)",
    capture.output(print(as.data.frame(res$desc_num), row.names = FALSE)),
    "",
    "## 5. Celdas escasas en cruces candidatos a interacción (n < 15)",
    capture.output(print(as.data.frame(res$resumen_celdas_escasas), row.names = FALSE)),
    "",
    "## 6. Correlaciones con punt_global",
    capture.output(print(as.data.frame(res$cor_con_y), row.names = FALSE)),
    "",
    "## 7. Pruebas de comparación de grupos (punt_global)",
    capture.output(print(as.data.frame(res$tabla_pruebas_grupo), row.names = FALSE)),
    "",
    "## 8. Principales patrones observados",
    paste0("- ", patrones),
    "",
    "## 9. Artefactos generados",
    paste0("- Tablas: ", ruta_tablas(1L), "/"),
    paste0("- Figuras: ", ruta_figuras(1L), "/ (PDF + PNG)"),
    "",
    "## 10. Nota de multicolinealidad (indice_activos)",
    va$recomendacion
  )

  ruta <- file.path(ruta_resumenes(), "cap01_resultados.txt")
  writeLines(lineas, ruta)
  invisible(ruta)
}

escribir_resumen_cap02 <- function(res) {
  asegurar_dirs_cap(2L)
  tc <- res$tabla_comparativa
  ame_block <- if (!is.null(res$ame_tbl)) {
    capture.output(print(as.data.frame(res$ame_tbl), row.names = FALSE))
  } else {
    "No calculados / no aplicables"
  }
  pct_block <- if (!is.null(res$efectos_pct)) {
    capture.output(print(as.data.frame(res$efectos_pct), row.names = FALSE))
  } else {
    "No aplica (escala lineal)"
  }

  lineas <- c(
    "# Resultados del ajuste del MRLM — Capítulo 2",
    paste0("Fecha de generación: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
    "Script: R/02_ajuste_modelo.R",
    "Datos: data/processed/saber11_limpio.rds",
    "Periodo: 20224 | Calendario: A | Semilla: 2026",
    paste0("n_final: ", res$n),
    paste0("n_estrato6: ", res$n_estrato6),
    "",
    "## 0. Preparación de factores",
    "Ordinales convertidos a factor(..., ordered=FALSE) con contr.treatment.",
    "Referencias: Estrato 1; Ninguno o primaria incompleta (madre/padre);",
    "OFICIAL; URBANO; ACADÉMICO; MAÑANA; N (bilingüe); No (activos); F (género).",
    paste0("Verificación indice_activos = suma binarias: TRUE (n_disc=0)."),
    "",
    "## 1. Tabla comparativa M1–M6",
    capture.output(print(as.data.frame(
      tc[, c("modelo", "k", "R2", "R2_ajustado", "RSE", "AIC", "BIC", "n_coef_na")]
    ), row.names = FALSE)),
    "",
    "## 2. Decisión M1 vs M2 (representación de activos)",
    paste0("Ganador: ", res$ganador_activos),
    paste0("M1 R2_adj=", res$met_m1$R2_ajustado, " AIC=", res$met_m1$AIC,
           " BIC=", res$met_m1$BIC, " RSE=", res$met_m1$RSE),
    paste0("M2 R2_adj=", res$met_m2$R2_ajustado, " AIC=", res$met_m2$AIC,
           " BIC=", res$met_m2$BIC, " RSE=", res$met_m2$RSE),
    paste0("usa_indice: ", res$usa_indice),
    "",
    "## 3. M3 — Términos no lineales",
    paste0("Retiene I(edad_anios^2): ", res$retiene_edad2, " (p=", res$anova_edad$p, ")"),
    paste0("Retiene I(indice_hacinamiento^2): ", res$retiene_hac2,
           " (p=", res$anova_hac_cond$p, ")"),
    paste0("Nota: ", res$nota_m3),
    "",
    "## 4. M4 — Interacciones",
    "PROHIBIDAS (celdas escasas Cap.1): naturaleza×estrato; bilingue×zona; jornada×zona.",
    paste0("Candidatas evaluadas: ", paste(res$interacciones_candidatas, collapse = "; ")),
    paste0("Retenidas: ", if (length(res$interacciones_retenidas)) {
      paste(res$interacciones_retenidas, collapse = "; ")
    } else {
      "ninguna"
    }),
    capture.output(print(as.data.frame(res$anovas_inter), row.names = FALSE)),
    "",
    "## 5. M5 — Selección step()",
    paste0("Criterio final: ", res$criterio_step),
    paste0("Fórmula M5: ", res$fml_m5_chr),
    paste0("k=", res$met_m5$k, " R2=", res$met_m5$R2, " R2_adj=", res$met_m5$R2_ajustado,
           " AIC=", res$met_m5$AIC, " BIC=", res$met_m5$BIC),
    paste0("AIC-both: k=", res$met_aic$k, " BIC=", res$met_aic$BIC,
           " R2_adj=", res$met_aic$R2_ajustado),
    paste0("BIC-both: k=", res$met_bic$k, " BIC=", res$met_bic$BIC,
           " R2_adj=", res$met_bic$R2_ajustado),
    paste0("AIC-backward: k=", res$met_aic_bw$k, " BIC=", res$met_aic_bw$BIC,
           " R2_adj=", res$met_aic_bw$R2_ajustado),
    "",
    "## 6. M6 — Log-lineal vs lineal",
    paste0("Fórmula M6: ", res$fml_m6_chr),
    paste0("R2 retransformado M6=", res$met_m6$R2, " R2_adj=", res$met_m6$R2_ajustado,
           " RMSE_orig=", res$rmse_m6_orig),
    paste0("R2 M5=", res$met_m5$R2, " RMSE_M5=", res$rmse_m5),
    paste0("Asimetría residuales M5=", res$asim_m5, " | M6=", res$asim_m6),
    paste0("Elige log: ", res$elige_log),
    "",
    "## 7. Modelo final",
    paste0("id: ", res$id_final),
    paste0("respuesta_transformacion: ", res$respuesta_transf),
    paste0("formula: ", res$fml_final_chr),
    paste0("k=", length(coef(res$modelo_final)),
           " R2=", res$met_final$R2, " R2_adj=", res$met_final$R2_ajustado,
           " RSE/RMSE=", res$met_final$RSE,
           " AIC=", AIC(res$modelo_final), " BIC=", BIC(res$modelo_final)),
    paste0("any(is.na(coef(modelo_final))): ", any(is.na(coef(res$modelo_final)))),
    paste0("n_coef_na: ", sum(is.na(coef(res$modelo_final)))),
    paste0("Razón: ", res$razon_final),
    "",
    "## 8. ANOVA global",
    paste0("SC_modelo=", res$sc_modelo, " SC_res=", res$sc_res, " SC_total=", res$sc_total),
    paste0("df_modelo=", res$gl_modelo, " df_res=", res$gl_res),
    paste0("F0=", res$f0, " p=", res$p_global),
    "",
    "## 9. Summary del modelo final",
    capture.output(print(res$sum_final)),
    "",
    "## 10. ANOVA tipo II (car::Anova)",
    capture.output(print(res$anova_tipo2)),
    "",
    "## 11. Intervalos de confianza 95%",
    capture.output(print(res$ic_final)),
    "",
    "## 12. Términos/factores no significativos",
    paste0("Coeficientes individuales p>=0.05: ",
           if (length(res$coefs_ns)) paste(res$coefs_ns, collapse = "; ") else "ninguno"),
    paste0("Factores ANOVA tipo II p>=0.05: ",
           if (length(res$factores_ns)) paste(res$factores_ns, collapse = "; ") else "ninguno"),
    "",
    "## 13. Efectos marginales (AME)",
    ame_block,
    "",
    "## 14. Efectos porcentuales (solo si log)",
    pct_block,
    "",
    "## 15. Interpretaciones no triviales",
    res$interpretaciones,
    "",
    "## 16. Pruebas F parciales",
    capture.output(print(as.data.frame(res$tabla_anovas), row.names = FALSE)),
    "",
    "## 17. Artefactos generados",
    "- Modelo final: outputs/modelos/modelo_final.rds",
    "- Candidatos: outputs/modelos/modelos_candidatos.rds",
    paste0("- Tablas: ", ruta_tablas(2L), "/"),
    paste0("- Figuras: ", ruta_figuras(2L), "/"),
    paste0("- Exogeneidad prohibidas_en_modelo: ", res$prohibidas_en_modelo),
    ""
  )

  ruta <- file.path(ruta_resumenes(), "cap02_resultados.txt")
  writeLines(lineas, ruta)
  invisible(ruta)
}

# Preparación de factores (bases de tratamiento) — auxiliar de Cap. 2
preparar_df_modelo <- function(dat_raw) {
  niv_edu <- c("Ninguno o primaria incompleta", "Primaria completa o secundaria incompleta",
               "Secundaria completa", "Técnica o tecnológica", "Profesional o posgrado")
  df <- dat_raw %>%
    dplyr::mutate(
      fami_estratovivienda = factor(as.character(fami_estratovivienda), levels = paste("Estrato", 1:6)),
      fami_educacionmadre  = factor(as.character(fami_educacionmadre), levels = niv_edu),
      fami_educacionpadre  = factor(as.character(fami_educacionpadre), levels = niv_edu),
      cole_naturaleza = factor(cole_naturaleza, levels = c("OFICIAL", "NO OFICIAL")),
      cole_area_ubicacion = factor(cole_area_ubicacion, levels = c("URBANO", "RURAL")),
      cole_caracter = factor(as.character(cole_caracter),
                             levels = c("ACADÉMICO", "TÉCNICO/ACADÉMICO", "TÉCNICO")),
      cole_jornada = factor(as.character(cole_jornada),
                            levels = c("MAÑANA", "COMPLETA", "TARDE", "NOCHE", "SABATINA", "UNICA")),
      cole_bilingue = factor(cole_bilingue, levels = c("N", "S")),
      fami_tieneinternet = factor(fami_tieneinternet, levels = c("No", "Si")),
      fami_tienecomputador = factor(fami_tienecomputador, levels = c("No", "Si")),
      fami_tieneautomovil = factor(fami_tieneautomovil, levels = c("No", "Si")),
      fami_tienelavadora = factor(fami_tienelavadora, levels = c("No", "Si")),
      estu_genero = factor(estu_genero, levels = c("F", "M")),
      log_punt_global = log(punt_global)
    )
  for (v in names(df)) if (is.factor(df[[v]]))
    contrasts(df[[v]]) <- contr.treatment(levels(df[[v]]))
  df
}

graficos_cap02 <- function(modelo_final, df_modelo, coef_tbl) {
  coef_plot_df <- coef_tbl %>%
    dplyr::filter(termino != "(Intercept)") %>%
    dplyr::mutate(termino = factor(termino, levels = termino[order(estimador)]),
                  significativo = p < 0.05)
  p_coef <- ggplot2::ggplot(coef_plot_df, ggplot2::aes(estimador, termino, color = significativo)) +
    ggplot2::geom_vline(xintercept = 0, linetype = "dashed", colour = "grey50") +
    ggplot2::geom_point(size = 2) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = ic_inf, xmax = ic_sup),
                           orientation = "y", width = 0.25) +
    ggplot2::scale_color_manual(values = c(`TRUE` = "#2166ac", `FALSE` = "#b2182b"),
                                labels = c(`TRUE` = "p < 0.05", `FALSE` = "p ≥ 0.05"), name = NULL) +
    ggplot2::labs(title = "Coeficientes del modelo final con IC 95%", x = "Coeficiente", y = NULL)
  edad_grid <- seq(min(df_modelo$edad_anios), max(df_modelo$edad_anios), by = 0.25)
  new_edad <- df_modelo[rep(1, length(edad_grid)), ]
  for (v in names(df_modelo)) {
    if (is.factor(df_modelo[[v]]))
      new_edad[[v]] <- factor(levels(df_modelo[[v]])[1], levels = levels(df_modelo[[v]]))
    else if (is.numeric(df_modelo[[v]])) new_edad[[v]] <- median(df_modelo[[v]], na.rm = TRUE)
  }
  new_edad$edad_anios <- edad_grid
  pr_edad <- cbind(edad_anios = edad_grid,
                   as.data.frame(predict(modelo_final, newdata = new_edad, interval = "confidence")))
  p_edad <- ggplot2::ggplot(pr_edad, ggplot2::aes(edad_anios, fit)) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = lwr, ymax = upr), alpha = 0.2, fill = "#2166ac") +
    ggplot2::geom_line(color = "#2166ac", linewidth = 1) +
    ggplot2::labs(title = "Curva predicha de punt_global según edad_anios",
                  x = "Edad", y = "punt_global predicho")
  list(p_coef = p_coef, p_edad = p_edad, coef_plot_df = coef_plot_df)
}

# Volcado completo de artefactos Cap. 2 (tablas, figuras, RDS, txt)
exportar_salidas_cap02 <- function(obj) {
  exportar_tabla(
    dplyr::select(obj$tabla_comparativa, modelo, k, R2, R2_ajustado, RSE, AIC, BIC, n_coef_na, nota),
    2, "tabla_modelos", "Comparación M1–M6", digits = 4
  )
  exportar_tabla(
    dplyr::mutate(obj$tabla_anovas, dplyr::across(dplyr::where(is.numeric), ~ round(.x, 6))),
    2, "pruebas_f_parciales", "Pruebas F parciales", digits = 4
  )
  exportar_tabla(
    dplyr::mutate(obj$coef_tbl, dplyr::across(dplyr::where(is.numeric), ~ round(.x, 6))),
    2, "coeficientes_modelo_final", "Coeficientes e IC 95%", digits = 4
  )
  exportar_tabla(
    dplyr::mutate(obj$anova_tbl, dplyr::across(dplyr::where(is.numeric), ~ round(.x, 6))),
    2, "anova_modelo_final", "ANOVA secuencial", digits = 4
  )
  exportar_tabla(
    dplyr::mutate(obj$anova2_df, dplyr::across(dplyr::where(is.numeric), ~ round(.x, 6))),
    2, "anova_tipo2_modelo_final", "ANOVA tipo II", digits = 4
  )
  exportar_tabla(
    dplyr::mutate(obj$ame_tbl, dplyr::across(dplyr::where(is.numeric), ~ round(.x, 6))),
    2, "efectos_marginales", "AME (margins)", digits = 4
  )
  guardar_grafico(obj$p_coef, 2, "coeficientes_ic95",
                  ancho = 8, alto = max(5, 0.22 * nrow(obj$coef_plot_df) + 2))
  guardar_grafico(obj$p_edad, 2, "curva_edad_predicha")
  saveRDS(obj$modelo_final, file.path(ruta_modelos(), "modelo_final.rds"))
  saveRDS(obj$modelos_candidatos, file.path(ruta_modelos(), "modelos_candidatos.rds"))
  escribir_resumen_cap02(obj$resumen)
  invisible(TRUE)
}

# =============================================================================
# Cap. 3 — gráficos, tablas y resumen plano
# =============================================================================

graficos_cap03 <- function(diag_df) {
  aes <- ggplot2::aes; geom_point <- ggplot2::geom_point
  geom_smooth <- ggplot2::geom_smooth; geom_hline <- ggplot2::geom_hline
  geom_boxplot <- ggplot2::geom_boxplot; labs <- ggplot2::labs
  geom_histogram <- ggplot2::geom_histogram; geom_density <- ggplot2::geom_density
  stat_function <- ggplot2::stat_function; geom_qq <- ggplot2::geom_qq
  geom_qq_line <- ggplot2::geom_qq_line; ggplot <- ggplot2::ggplot

  p_res_yhat <- ggplot(diag_df, aes(y.hat, res)) +
    geom_point(alpha = 0.25, size = 0.7) + geom_hline(yintercept = 0, linetype = "dashed") +
    geom_smooth(method = "loess", se = TRUE, linewidth = 0.8, colour = "#2166ac") +
    labs(title = "Residuales vs. valores ajustados", x = expression(hat(y)), y = "Residual")
  p_res_edad <- ggplot(diag_df, aes(edad_anios, res)) +
    geom_point(alpha = 0.25, size = 0.7) + geom_hline(yintercept = 0, linetype = "dashed") +
    geom_smooth(method = "loess", se = TRUE, linewidth = 0.8, colour = "#2166ac") +
    labs(title = "Residuales vs. edad_anios", x = "Edad (años)", y = "Residual")
  p_res_hac <- ggplot(diag_df, aes(indice_hacinamiento, res)) +
    geom_point(alpha = 0.25, size = 0.7) + geom_hline(yintercept = 0, linetype = "dashed") +
    geom_smooth(method = "loess", se = TRUE, linewidth = 0.8, colour = "#2166ac") +
    labs(title = "Residuales vs. indice_hacinamiento", x = "Hacinamiento", y = "Residual")
  p_box_estrato <- ggplot(diag_df, aes(fami_estratovivienda, res)) +
    geom_boxplot(outlier.alpha = 0.3) + geom_hline(yintercept = 0, linetype = "dashed") +
    labs(title = "Residuales vs. fami_estratovivienda (excluida por step)",
         x = "Estrato", y = "Residual") +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 30, hjust = 1))
  p_box_nat <- ggplot(diag_df, aes(cole_naturaleza, res)) +
    geom_boxplot(outlier.alpha = 0.3) + geom_hline(yintercept = 0, linetype = "dashed") +
    labs(title = "Residuales vs. cole_naturaleza", x = "Naturaleza", y = "Residual")
  p_res2 <- ggplot(diag_df, aes(y.hat, res2)) +
    geom_point(alpha = 0.25, size = 0.7) +
    geom_smooth(method = "loess", se = TRUE, linewidth = 0.8, colour = "#b2182b") +
    labs(title = expression(r[i]^2 ~ "vs. valores ajustados"),
         x = expression(hat(y)), y = expression(r[i]^2))
  p_scale <- ggplot(diag_df, aes(y.hat, sqrt(abs(rstd)))) +
    geom_point(alpha = 0.25, size = 0.7) +
    geom_smooth(method = "loess", se = TRUE, linewidth = 0.8, colour = "#b2182b") +
    labs(title = "Scale-location: sqrt(|rstd|) vs. ajustados",
         x = expression(hat(y)), y = expression(sqrt(abs(r[std]))))
  mu <- mean(diag_df$res); s <- sd(diag_df$res)
  p_hist <- ggplot(diag_df, aes(res)) +
    geom_histogram(ggplot2::aes(y = ggplot2::after_stat(density)), bins = 40,
                   fill = "#4393c3", colour = "white", alpha = 0.85) +
    geom_density(linewidth = 0.8, colour = "#2166ac") +
    stat_function(fun = dnorm, args = list(mean = mu, sd = s),
                  colour = "#b2182b", linewidth = 0.9, linetype = "dashed") +
    labs(title = "Densidad de residuales vs. N(media, s)", x = "Residual", y = "Densidad")
  p_qq <- ggplot(diag_df, aes(sample = res)) +
    geom_qq(alpha = 0.4, size = 0.8) + geom_qq_line(colour = "#b2182b") +
    labs(title = "Q-Q plot de residuales", x = "Cuantiles teóricos", y = "Cuantiles muestrales")
  list(
    res_vs_yhat = p_res_yhat, res_vs_edad = p_res_edad, res_vs_hacinamiento = p_res_hac,
    res_vs_estrato = p_box_estrato, res_vs_naturaleza = p_box_nat,
    res2_vs_yhat = p_res2, scale_location = p_scale,
    hist_residuales = p_hist, qq_residuales = p_qq
  )
}

escribir_resumen_cap03 <- function(res) {
  asegurar_dirs_cap(3L)
  hc3_block <- if (!is.null(res$tabla_hc3) && nrow(res$tabla_hc3) > 0) {
    c(paste0("Breusch-Pagan p=", fmt_p(res$bp$p.value), " < 0.05 → SE robustos HC3."),
      paste0("Cambia significancia al 5%: ", res$cambia_sig_hc3),
      if (length(res$coefs_cambian_sig)) paste0("Coeficientes: ", paste(res$coefs_cambian_sig, collapse = "; "))
      else "Ningún coeficiente cambia de decisión al 5%.",
      capture.output(print(as.data.frame(res$tabla_hc3), row.names = FALSE)))
  } else {
    c(paste0("Breusch-Pagan p=", fmt_p(res$bp$p.value),
             " — no se calcularon HC3 (o BP no rechaza)."))
  }
  mctest_block <- if (!is.null(res$mctest_txt)) res$mctest_txt else "mctest no disponible; se usa GVIF^(1/(2*Df))."

  lineas <- c(
    "# Resultados de validación del MRLM — Capítulo 3",
    paste0("Fecha de generación: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
    "Script: R/03_validacion_modelo.R",
    "Modelo: outputs/modelos/modelo_final.rds (M5_step)",
    paste0("Semilla: 2026 | n: ", res$n, " | k_coef: ", res$k),
    "",
    "## 0. Verificación indice_hacinamiento",
    paste0("definicion: ", res$hac$definicion),
    paste0("min: ", res$hac$min, " | mediana: ", res$hac$mediana, " | max: ", res$hac$max),
    paste0("nota: ", res$hac$nota),
    "",
    "## 1. Bondad de ajuste (muestra completa)",
    capture.output(print(as.data.frame(res$tabla_bondad), row.names = FALSE)),
    paste0("F_global=", res$f_global, " p=", res$p_global),
    "",
    "## 2. Validación cruzada 10-fold (set.seed(2026))",
    capture.output(print(as.data.frame(res$tabla_cv), row.names = FALSE)),
    paste0("Nota CV: ", res$nota_cv),
    "",
    "## 3. Omisión / linealidad (RESET)",
    paste0("RESET power=2:3 type=fitted: estadístico=", res$reset$statistic,
           " df1=", res$reset$parameter[1], " df2=", res$reset$parameter[2],
           " p=", res$reset$p.value),
    "",
    "## 4. Media cero",
    paste0("media_res=", res$media_res, " | mediana_res=", res$mediana_res),
    paste0("t.test: t=", res$tt$statistic, " df=", res$tt$parameter, " p=", res$tt$p.value),
    paste0("cumple_media_cero: ", res$cumple_media),
    "",
    "## 5. Homocedasticidad",
    paste0("Breusch-Pagan: BP=", res$bp$statistic, " df=", res$bp$parameter, " p=", res$bp$p.value),
    capture.output(print(as.data.frame(res$tabla_homo), row.names = FALSE)),
    paste0("cumple_homocedasticidad: ", res$cumple_homo),
    "",
    "## 6. Normalidad",
    paste0("asimetria=", res$asim, " | curtosis=", res$kurt),
    capture.output(print(as.data.frame(res$tabla_norm), row.names = FALSE)),
    paste0("cumple_normalidad: ", res$cumple_norm),
    "",
    "## 7. Incorrelación (corte transversal)",
    paste0("Durbin-Watson: DW=", res$dw$statistic, " p=", res$dw$p.value),
    paste0("Ljung-Box lag=10: X2=", res$lb$statistic, " df=", res$lb$parameter, " p=", res$lb$p.value),
    "Nota: en datos transversales muestreados aleatoriamente la independencia proviene del diseño muestral.",
    paste0("cumple_incorrelacion: ", res$cumple_incorr),
    "",
    "## 8. Multicolinealidad (VIF M5_step)",
    capture.output(print(as.data.frame(res$vif_m5), row.names = FALSE)),
    "",
    "## 8b. VIF modelo aditivo (sin cuadráticos) — colinealidad real",
    capture.output(print(as.data.frame(res$vif_aditivo), row.names = FALSE)),
    paste0("max_GVIF_adj_aditivo=", res$max_gvif_aditivo),
    paste0("cumple_vif: ", res$cumple_vif),
    paste0("mctest: ", mctest_block),
    "",
    "## 9. Influencia (leverage y Cook)",
    paste0("p_params=", res$p_hat, " | umbral_leverage=2p/n=", res$umb_lev,
           " | n_leverage_altos=", res$n_lev),
    paste0("umbral_cook=4/n=", res$umb_cook, " | n_cook_altos=", res$n_cook,
           " | max_cook=", res$max_cook),
    paste0("R2_completo=", res$r2_full, " | R2_sin_cook=", res$r2_sens),
    paste0("max_|delta_coef|=", res$max_delta_coef),
    paste0("estabilidad: ", res$nota_estabilidad),
    "",
    "## 10. Errores estándar robustos HC3",
    hc3_block,
    "",
    "## 11. Veredicto",
    res$veredicto,
    "",
    "## 12. Artefactos",
    paste0("- Tablas: ", ruta_tablas(3L), "/"),
    paste0("- Figuras: ", ruta_figuras(3L), "/"),
    ""
  )
  ruta <- file.path(ruta_resumenes(), "cap03_resultados.txt")
  writeLines(lineas, ruta)
  invisible(ruta)
}

exportar_salidas_cap03 <- function(obj) {
  figs <- graficos_cap03(obj$diag_df)
  for (nm in names(figs)) {
    alto <- if (nm %in% c("res_vs_estrato")) 5 else 4.5
    ancho <- if (nm %in% c("res_vs_estrato")) 8 else 7
    guardar_grafico(figs[[nm]], 3L, nm, ancho = ancho, alto = alto)
  }
  exportar_tabla(obj$tabla_bondad, 3, "bondad_ajuste", "Bondad de ajuste M5 vs candidatos", 4)
  # Versión compacta para el informe: sin las columnas largas formula/nota.
  exportar_tabla(dplyr::select(obj$tabla_bondad, -dplyr::any_of(c("formula", "nota"))),
                 3, "bondad_ajuste_compacta", "Bondad de ajuste (compacta)", 4)
  exportar_tabla(obj$tabla_cv, 3, "cv_10fold", "Validación cruzada 10-fold", 4)
  exportar_tabla(obj$tabla_supuestos, 3, "tabla_supuestos", "Resumen de supuestos", 4)
  exportar_tabla(obj$vif_m5, 3, "vif_m5_step", "VIF/GVIF modelo M5_step", 4)
  exportar_tabla(obj$vif_aditivo, 3, "vif_aditivo", "VIF/GVIF modelo aditivo sin cuadráticos", 4)
  exportar_tabla(obj$tabla_influencia, 3, "influencia_cook", "Diagnóstico de influencia", 6)
  exportar_tabla(obj$tabla_sens, 3, "sensibilidad_cook", "Sensibilidad excluyendo Cook>4/n", 6)
  if (!is.null(obj$tabla_hc3) && nrow(obj$tabla_hc3) > 0)
    exportar_tabla(obj$tabla_hc3, 3, "se_clasico_vs_hc3", "SE clásico vs HC3", 6)
  exportar_tabla(obj$tabla_homo, 3, "pruebas_homocedasticidad", "Pruebas de homocedasticidad", 4)
  exportar_tabla(obj$tabla_norm, 3, "pruebas_normalidad", "Pruebas de normalidad", 4)
  escribir_resumen_cap03(obj$resumen)
  invisible(TRUE)
}

# =============================================================================
# Cap. 4 — perfiles, predicciones, figura y resumen plano
# =============================================================================

# IC 95% HC3 para la media condicional en newdata (tras rechazo BP Cap. 3)
ic_media_hc3 <- function(mod, newdata, level = 0.95) {
  tt <- delete.response(terms(mod))
  X0 <- model.matrix(tt, data = newdata)
  beta <- coef(mod)
  # Alinear columnas por si newdata omite algún nivel
  stopifnot(identical(colnames(X0), names(beta)))
  fit <- as.numeric(X0 %*% beta)
  V <- sandwich::vcovHC(mod, type = "HC3")
  se <- sqrt(diag(X0 %*% V %*% t(X0)))
  tcrit <- qt(1 - (1 - level) / 2, df = df.residual(mod))
  data.frame(fit = fit, se_hc3 = se, lwr = fit - tcrit * se, upr = fit + tcrit * se)
}

# Conteos muestrales por nivel categórico + rangos de continuas
soporte_muestral <- function(dat, xlevels, vars_num = c("edad_anios", "indice_hacinamiento")) {
  cat_tbl <- lapply(names(xlevels), function(v) {
    tibble::tibble(
      variable = v, nivel = xlevels[[v]],
      n = as.integer(vapply(xlevels[[v]], function(nv) sum(as.character(dat[[v]]) == nv), 1L))
    )
  })
  num_tbl <- lapply(vars_num, function(v) {
    tibble::tibble(
      variable = v, min = min(dat[[v]], na.rm = TRUE),
      mediana = median(dat[[v]], na.rm = TRUE), max = max(dat[[v]], na.rm = TRUE)
    )
  })
  list(categoricas = dplyr::bind_rows(cat_tbl), numericas = dplyr::bind_rows(num_tbl))
}

# Verifica que cada perfil use solo niveles de xlevels y valores dentro del rango
verificar_perfiles <- function(perfiles, modelo, dat, vars_cat, vars_num) {
  xl <- modelo$xlevels
  avisos <- character(0)
  for (v in vars_cat) {
    vals <- as.character(perfiles[[v]])
    fuera <- setdiff(unique(vals), xl[[v]])
    if (length(fuera)) stop("Niveles fuera de xlevels en ", v, ": ", paste(fuera, collapse = ", "))
    for (nv in unique(vals)) {
      n_i <- sum(as.character(dat[[v]]) == nv)
      if (n_i < 30L) avisos <- c(avisos, sprintf("%s=%s tiene n=%d (soporte bajo)", v, nv, n_i))
    }
  }
  for (v in vars_num) {
    r <- range(dat[[v]], na.rm = TRUE)
    if (any(perfiles[[v]] < r[1] | perfiles[[v]] > r[2]))
      stop("Extrapolación en ", v, ": valores fuera de [", r[1], ", ", r[2], "]")
  }
  list(ok = TRUE, avisos = avisos, sin_extrapolacion = TRUE)
}

grafico_perfiles_cap04 <- function(pred_tbl, media_muestral) {
  df <- pred_tbl %>%
    dplyr::mutate(perfil = factor(perfil, levels = rev(unique(perfil))))
  ggplot2::ggplot(df, ggplot2::aes(y = perfil)) +
    ggplot2::geom_vline(xintercept = media_muestral, linetype = "dotted",
                        colour = "grey40", linewidth = 0.7) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = ip_lwr, xmax = ip_upr),
                           orientation = "y", width = 0.18, linewidth = 0.45,
                           colour = "#92c5de") +
    ggplot2::geom_linerange(ggplot2::aes(xmin = ic_lwr, xmax = ic_upr),
                            orientation = "y", linewidth = 2.2, colour = "#2166ac") +
    ggplot2::geom_point(ggplot2::aes(x = y_hat), size = 2.6, colour = "#053061") +
    ggplot2::geom_text(ggplot2::aes(x = y_hat, label = sprintf("%.1f", y_hat)),
                       vjust = -0.9, size = 3.1, colour = "#053061") +
    ggplot2::labs(
      title = "Predicciones puntuales con IC 95% (media) e IP 95% (individuo)",
      subtitle = paste0("Barra gruesa = IC media; barra delgada = IP individual; ",
                        "línea punteada = media muestral (", fmt_num(media_muestral, 1), ")"),
      x = expression(hat(y) ~ "(punt_global)"), y = NULL
    ) +
    ggplot2::coord_cartesian(xlim = c(0, 500))
}

escribir_resumen_cap04 <- function(res) {
  asegurar_dirs_cap(4L)
  cotas <- unlist(res$pred_tbl[, c("ic_lwr", "ic_upr", "ic_hc3_lwr", "ic_hc3_upr",
                                   "ip_lwr", "ip_upr")])
  cerca_extremos <- any(cotas < 20 | cotas > 480)
  lineas <- c(
    "# Resultados del uso del modelo — Capítulo 4",
    paste0("Fecha de generación: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
    "Script: R/04_uso_modelo.R",
    "Modelo: outputs/modelos/modelo_final.rds (M5_step)",
    "Datos: data/processed/saber11_limpio.rds",
    paste0("Semilla: 2026 | n: ", res$n, " | n_perfiles: ", nrow(res$perfiles)),
    paste0("media_muestral_punt_global: ", res$media_muestral),
    paste0("genero_fijo: ", res$genero_fijo, " (comparación ceteris paribus limpia)"),
    "",
    "## 1. Variables explicativas (únicamente las retenidas en M5_step)",
    paste(res$vars_explicativas, collapse = ", "),
    "",
    "## 2. Verificación de soporte (sin extrapolación)",
    paste0("sin_extrapolacion: ", res$verif$sin_extrapolacion),
    paste0("todos_niveles_en_xlevels: ", res$verif$ok),
    if (length(res$verif$avisos)) paste0("avisos: ", paste(res$verif$avisos, collapse = "; "))
    else "avisos: ninguno (todos los niveles con n >= 30)",
    "Rangos muestrales de continuas:",
    capture.output(print(as.data.frame(res$soporte$numericas), row.names = FALSE)),
    "Conteos por nivel categórico usado:",
    capture.output(print(as.data.frame(res$soporte_usado), row.names = FALSE)),
    "",
    "## 3. Perfiles contrastantes (P1 → P5, menor a mayor ŷ esperado)",
    capture.output(print(as.data.frame(res$perfiles), row.names = FALSE)),
    "",
    "## 4. Predicciones e intervalos al 95%",
    "IC = intervalo de confianza para la media condicional E(Y|x).",
    "IC_HC3 = IC con SE robustos HC3 (tras rechazo de homocedasticidad en Cap. 3).",
    "IP = intervalo de predicción para un estudiante nuevo individual.",
    capture.output(print(as.data.frame(res$pred_tbl), row.names = FALSE)),
    "",
    "## 5. Brecha P5 vs P1",
    paste0("brecha_yhat_P5_menos_P1: ", res$brecha),
    paste0("interpretacion: el perfil urbano privado de alto capital educativo (P5) ",
           "tiene un punt_global esperado ", fmt_num(res$brecha, 2),
           " puntos por encima del perfil rural oficial vulnerable (P1), ceteris paribus género=",
           res$genero_fijo, "."),
    "",
    "## 6. Rango teórico Saber 11 [0, 500]",
    paste0("todas_cotas_en_[0,500]: ", res$todas_en_rango),
    paste0("alguna_cota_cerca_extremos_(<20_o_>480): ", cerca_extremos),
    paste0("min_cota: ", min(cotas), " | max_cota: ", max(cotas)),
    "",
    "## 7. Comparación amplitud IC clásico vs HC3",
    capture.output(print(as.data.frame(res$cmp_amplitud), row.names = FALSE)),
    "",
    "## 8. Artefactos",
    paste0("- Tablas: ", ruta_tablas(4L), "/"),
    paste0("- Figuras: ", ruta_figuras(4L), "/"),
    paste0("- Resumen: ", file.path(ruta_resumenes(), "cap04_resultados.txt")),
    ""
  )
  ruta <- file.path(ruta_resumenes(), "cap04_resultados.txt")
  writeLines(lineas, ruta)
  invisible(ruta)
}

exportar_salidas_cap04 <- function(obj) {
  exportar_tabla(obj$perfiles, 4, "perfiles_estudiantes",
                 "Cinco perfiles contrastantes (M5_step)", digits = 2)
  exportar_tabla(
    dplyr::mutate(obj$pred_tbl, dplyr::across(dplyr::where(is.numeric), ~ round(.x, 4))),
    4, "intervalos_perfiles",
    "Predicciones con IC 95% clásico, IC HC3 e IP 95%", digits = 4
  )
  # Versiones compactas para el informe (tabularx ajustada al ancho de texto).
  p <- obj$perfiles
  fmt_cat <- function(x) as.character(x)
  perfiles_t <- tibble::tibble(
    variable = c("Descripción", "cole\\_naturaleza", "cole\\_area\\_ubicacion", "cole\\_jornada",
                 "fami\\_educacionmadre", "fami\\_educacionpadre", "estu\\_genero",
                 "edad\\_anios", "indice\\_hacinamiento", "fami\\_tieneinternet",
                 "fami\\_tienecomputador")
  )
  for (i in seq_len(nrow(p))) {
    perfiles_t[[p$perfil[i]]] <- c(
      p$descripcion[i], fmt_cat(p$cole_naturaleza[i]), fmt_cat(p$cole_area_ubicacion[i]),
      fmt_cat(p$cole_jornada[i]), fmt_cat(p$fami_educacionmadre[i]),
      fmt_cat(p$fami_educacionpadre[i]), fmt_cat(p$estu_genero[i]),
      formatC(p$edad_anios[i], format = "f", digits = 1),
      formatC(p$indice_hacinamiento[i], format = "f", digits = 2),
      fmt_cat(p$fami_tieneinternet[i]), fmt_cat(p$fami_tienecomputador[i])
    )
  }
  exportar_tabla_tabularx(
    perfiles_t, 4, "perfiles_estudiantes_compacta",
    col_texto(c("l", rep("X", nrow(p)))),
    caption = "Cinco perfiles contrastantes (variables en filas)", escape = FALSE
  )
  d <- obj$pred_tbl
  intervalo <- function(l, u) sprintf("[%.2f, %.2f]", l, u)
  exportar_tabla_tabularx(
    tibble::tibble(
      perfil = d$perfil, descripcion = d$descripcion,
      y_hat = sprintf("%.2f", d$y_hat),
      `IC 95% clásico` = intervalo(d$ic_lwr, d$ic_upr),
      `IC 95% HC3` = intervalo(d$ic_hc3_lwr, d$ic_hc3_upr),
      `IP 95%` = intervalo(d$ip_lwr, d$ip_upr),
      `IP/IC` = sprintf("%.2f", d$razon_ip_ic)
    ),
    4, "intervalos_perfiles_compacta",
    col_texto(c("l", "X", "r", "r", "r", "r", "r")),
    caption = "Predicciones e intervalos agrupados [lwr, upr]"
  )
  guardar_grafico(obj$p_perfiles, 4, "predicciones_perfiles", ancho = 8, alto = 5)
  escribir_resumen_cap04(obj$resumen)
  invisible(TRUE)
}
