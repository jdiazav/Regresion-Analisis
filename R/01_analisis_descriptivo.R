#!/usr/bin/env Rscript
# R/01_analisis_descriptivo.R — Cap. 1 (solo análisis; exportar vía utils)
# Ejecución: Rscript R/01_analisis_descriptivo.R

options(scipen = 999, stringsAsFactors = FALSE)
set.seed(2026)
suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(tibble); library(stringr)
  library(purrr); library(ggplot2); library(knitr)
})
source("R/utils_exportacion.R")
theme_set(tema_informe())
asegurar_dirs_cap(1L)

# ---- 1. Lectura y verificación ----------------------------------------------
dat <- readRDS("data/processed/saber11_limpio.rds")
vars_esperadas <- c(
  "punt_global", "fami_estratovivienda", "cole_naturaleza", "cole_area_ubicacion",
  "cole_caracter", "cole_jornada", "cole_bilingue", "fami_educacionmadre",
  "fami_educacionpadre", "fami_tieneinternet", "fami_tienecomputador",
  "fami_tieneautomovil", "fami_tienelavadora", "estu_genero", "edad_anios",
  "indice_hacinamiento", "indice_activos"
)
stopifnot(identical(sort(names(dat)), sort(vars_esperadas)))
dat <- dat[, vars_esperadas]
n_final <- nrow(dat)
stopifnot(n_final >= 3000L, n_final <= 4500L, !anyNA(dat))

# ---- 2. Verificación exacta de indice_activos -------------------------------
bin_si <- function(x) as.integer(as.character(x) == "Si")
suma_activos <- bin_si(dat$fami_tieneinternet) + bin_si(dat$fami_tienecomputador) +
  bin_si(dat$fami_tieneautomovil) + bin_si(dat$fami_tienelavadora)
es_suma_exacta <- isTRUE(all(dat$indice_activos == suma_activos))
stopifnot(es_suma_exacta)
verificacion_activos <- list(
  es_suma_exacta = TRUE, n_discrepancias = 0L,
  correlacion_con_suma = unname(cor(dat$indice_activos, suma_activos)),
  formula = "indice_activos = I(fami_tieneinternet=='Si') + I(fami_tienecomputador=='Si') + I(fami_tieneautomovil=='Si') + I(fami_tienelavadora=='Si')",
  recomendacion = paste("indice_activos es combinación lineal exacta de las cuatro binarias.",
                        "En el MRLM usar el índice O las dummies, nunca ambos a la vez",
                        "(singularidad de X'X / VIF infinito).")
)

# ---- 3. Tabla descriptiva ---------------------------------------------------
vars_num <- c("punt_global", "edad_anios", "indice_hacinamiento", "indice_activos")
vars_cat <- setdiff(vars_esperadas, vars_num)
desc_num <- map_dfr(vars_num, function(v) {
  x <- dat[[v]]; qs <- quantile(x, c(.25, .5, .75), names = FALSE)
  tibble(variable = v, media = mean(x), de = sd(x), mediana = qs[2],
         iqr = qs[3] - qs[1], min = min(x), max = max(x))
})
desc_cat <- map_dfr(vars_cat, function(v)
  dat %>% count(nivel = .data[[v]], name = "n") %>%
    mutate(variable = v, nivel = as.character(nivel), pct = 100 * n / sum(n), .before = 1))
tabla_descriptiva <- bind_rows(
  desc_num %>% transmute(Variable = variable, Tipo = "Numérica", Niveles_o_unidad = variable,
    n = n_final, pct = 100, media = round(media, 2), DE = round(de, 2),
    mediana = round(mediana, 2), IQR = round(iqr, 2), min = round(min, 2), max = round(max, 2)),
  desc_cat %>% transmute(Variable = variable, Tipo = "Categórica", Niveles_o_unidad = nivel,
    n, pct = round(pct, 2), media = NA_real_, DE = NA_real_, mediana = NA_real_,
    IQR = NA_real_, min = NA_real_, max = NA_real_)
)

# ---- 4. Contingencias (celdas n < 15) ---------------------------------------
umbral <- 15L
cruces <- list(
  c(slug = "contingencia_naturaleza_x_zona", v1 = "cole_naturaleza", v2 = "cole_area_ubicacion"),
  c(slug = "contingencia_naturaleza_x_estrato", v1 = "cole_naturaleza", v2 = "fami_estratovivienda"),
  c(slug = "contingencia_bilingue_x_zona", v1 = "cole_bilingue", v2 = "cole_area_ubicacion"),
  c(slug = "contingencia_jornada_x_zona", v1 = "cole_jornada", v2 = "cole_area_ubicacion")
)
resultados_cruces <- lapply(cruces, function(cr) {
  tab <- as.data.frame(table(dat[[cr["v1"]]], dat[[cr["v2"]]]), stringsAsFactors = FALSE)
  names(tab) <- c(cr["v1"], cr["v2"], "n")
  tab <- mutate(tab, pct_fila = round(100 * n / ave(n, .data[[cr["v1"]]], FUN = sum), 2),
                alerta_n_lt_15 = ifelse(n < umbral, "SI", "NO"))
  esc <- filter(tab, n < umbral)
  list(slug = cr["slug"], v1 = cr["v1"], v2 = cr["v2"],
       etiqueta = paste(cr["v1"], "×", cr["v2"]), tabla = tab, celdas_escasas = esc)
})
resumen_celdas_escasas <- map_dfr(resultados_cruces, function(rc) {
  if (!nrow(rc$celdas_escasas))
    return(tibble(cruce = rc$etiqueta, n_celdas_escasas = 0L, detalle = "Sin celdas con n < 15"))
  tibble(cruce = rc$etiqueta, n_celdas_escasas = nrow(rc$celdas_escasas),
         detalle = paste0(rc$celdas_escasas[[rc$v1]], " × ", rc$celdas_escasas[[rc$v2]],
                          " (n=", rc$celdas_escasas$n, ")", collapse = "; "))
})

# ---- 5. Correlaciones Pearson / Spearman ------------------------------------
pares <- utils::combn(vars_num, 2, simplify = FALSE)
calc_cor <- function(par, metodo) {
  ct <- suppressWarnings(cor.test(dat[[par[1]]], dat[[par[2]]], method = metodo))
  tibble(par = paste0(par[1], "~", par[2]), metodo = tools::toTitleCase(metodo),
         r = round(unname(ct$estimate), 4), p = signif(ct$p.value, 4))
}
tabla_correlaciones <- bind_rows(map_dfr(pares, calc_cor, "pearson"),
                                 map_dfr(pares, calc_cor, "spearman"))
cor_con_y <- filter(tabla_correlaciones, str_detect(par, "punt_global"))

# ---- 6. Resúmenes y pruebas por grupos --------------------------------------
factores_grupo <- c("fami_estratovivienda", "cole_naturaleza", "cole_area_ubicacion",
  "fami_educacionmadre", "fami_educacionpadre", "cole_jornada",
  "cole_bilingue", "fami_tieneinternet", "fami_tienecomputador")
eta2_anova <- function(y, g) {
  sm <- summary(aov(y ~ g))[[1]]
  list(eta2 = sm["g", "Sum Sq"] / sum(sm[["Sum Sq"]]), f = sm["g", "F value"], p = sm["g", "Pr(>F)"])
}
res_grupos <- lapply(factores_grupo, function(factor) {
  g <- dat[[factor]]; y <- dat$punt_global; an <- eta2_anova(y, g)
  desc <- dat %>% group_by(nivel = .data[[factor]]) %>%
    summarise(n = n(), media = mean(punt_global), de = sd(punt_global),
              mediana = median(punt_global), iqr = IQR(punt_global), .groups = "drop") %>%
    mutate(factor = factor, nivel = as.character(nivel), .before = 1)
  if (nlevels(g) == 2L) {
    tt <- t.test(y ~ g); ww <- wilcox.test(y ~ g, exact = FALSE)
    prueba <- tibble(factor, tipo_prueba = "t_welch+wilcoxon",
                     estadistico_t = unname(tt$statistic), p_t = tt$p.value,
                     estadistico_w = unname(ww$statistic), p_w = ww$p.value,
                     eta2 = an$eta2, f_anova = an$f, p_anova = an$p, p_kruskal = NA_real_)
  } else {
    kw <- kruskal.test(y ~ g)
    prueba <- tibble(factor, tipo_prueba = "anova+kruskal",
                     estadistico_t = NA_real_, p_t = NA_real_, estadistico_w = NA_real_, p_w = NA_real_,
                     eta2 = an$eta2, f_anova = an$f, p_anova = an$p, p_kruskal = kw$p.value)
  }
  list(descriptivo = desc, prueba = prueba)
})
tabla_y_por_grupo <- bind_rows(lapply(res_grupos, `[[`, "descriptivo")) %>%
  mutate(across(c(media, de, mediana, iqr), ~ round(.x, 2)))
tabla_pruebas_grupo <- bind_rows(lapply(res_grupos, `[[`, "prueba")) %>%
  mutate(across(where(is.numeric), ~ signif(.x, 4)))
cramer_v <- function(x, y) {
  tbl <- table(x, y); chi <- suppressWarnings(chisq.test(tbl, correct = FALSE))
  list(v = sqrt(unname(chi$statistic) / (sum(tbl) * (min(dim(tbl)) - 1))), p = chi$p.value)
}
tabla_cramer <- map_dfr(list(
  c("fami_estratovivienda", "cole_naturaleza"), c("fami_estratovivienda", "cole_area_ubicacion"),
  c("cole_naturaleza", "cole_area_ubicacion"), c("fami_educacionmadre", "fami_estratovivienda"),
  c("cole_jornada", "cole_area_ubicacion"), c("cole_bilingue", "cole_naturaleza"),
  c("fami_tieneinternet", "fami_estratovivienda")
), function(par) {
  cv <- cramer_v(dat[[par[1]]], dat[[par[2]]])
  tibble(par = paste0(par[1], "~", par[2]), v = round(cv$v, 4), p = signif(cv$p, 4))
})

# ---- 7. Gráficas ggplot2 ----------------------------------------------------
p_hist <- ggplot(dat, aes(punt_global)) +
  geom_histogram(aes(y = after_stat(density)), bins = 30, fill = "#4C78A8", colour = "white", alpha = .85) +
  geom_density(colour = "#E45756", linewidth = 1) +
  geom_vline(xintercept = c(mean(dat$punt_global), median(dat$punt_global)),
             linetype = c("dashed", "dotted"), colour = c("#72B7B2", "#F58518")) +
  labs(title = "Distribución de punt_global", x = "Puntaje global", y = "Densidad")
p_estrato <- ggplot(dat, aes(fami_estratovivienda, punt_global, fill = fami_estratovivienda)) +
  geom_violin(alpha = .35, colour = NA) + geom_boxplot(width = .18, outlier.size = .6) +
  scale_fill_brewer(palette = "Blues") + guides(fill = "none") +
  labs(title = "punt_global según estrato", x = "Estrato", y = "Puntaje") +
  theme(axis.text.x = element_text(angle = 20, hjust = 1))
p_edu <- ggplot(dat, aes(fami_educacionmadre, punt_global, fill = fami_educacionmadre)) +
  geom_violin(alpha = .35, colour = NA) + geom_boxplot(width = .18, outlier.size = .6) +
  scale_fill_brewer(palette = "Greens") + guides(fill = "none") +
  labs(title = "punt_global según educación de la madre", x = NULL, y = "Puntaje") +
  theme(axis.text.x = element_text(angle = 25, hjust = 1, size = 8))
p_nat <- ggplot(dat, aes(cole_area_ubicacion, punt_global, fill = cole_naturaleza)) +
  geom_violin(alpha = .3, position = position_dodge(.8), colour = NA) +
  geom_boxplot(width = .2, outlier.size = .5, position = position_dodge(.8)) +
  scale_fill_manual(values = c("OFICIAL" = "#4C78A8", "NO OFICIAL" = "#F58518")) +
  labs(title = "punt_global por zona y naturaleza", x = "Área", y = "Puntaje", fill = "Naturaleza")
p_jor <- ggplot(dat, aes(cole_jornada, punt_global, fill = cole_jornada)) +
  geom_violin(alpha = .3, colour = NA) + geom_boxplot(width = .18, outlier.size = .5) +
  scale_fill_brewer(palette = "Set2") + guides(fill = "none") +
  labs(title = "punt_global según jornada", x = "Jornada", y = "Puntaje") +
  theme(axis.text.x = element_text(angle = 20, hjust = 1))
p_edad <- ggplot(dat, aes(edad_anios, punt_global)) +
  geom_point(alpha = .15, size = 1, colour = "#4C78A8") +
  geom_smooth(method = "loess", formula = y ~ x, colour = "#E45756", alpha = .2) +
  labs(title = "punt_global vs edad_anios", x = "Edad", y = "Puntaje")
p_hac <- ggplot(dat, aes(indice_hacinamiento, punt_global)) +
  geom_point(alpha = .15, size = 1, colour = "#72B7B2") +
  geom_smooth(method = "loess", formula = y ~ x, colour = "#E45756", alpha = .2) +
  labs(title = "punt_global vs indice_hacinamiento", x = "Hacinamiento", y = "Puntaje")
medias_int <- dat %>% group_by(fami_estratovivienda, cole_naturaleza) %>%
  summarise(n = n(), media = mean(punt_global), ee = sd(punt_global) / sqrt(n()), .groups = "drop")
p_int <- ggplot(medias_int, aes(fami_estratovivienda, media, colour = cole_naturaleza, group = cole_naturaleza)) +
  geom_line(linewidth = .9) + geom_point(aes(size = n)) +
  geom_errorbar(aes(ymin = media - 1.96 * ee, ymax = media + 1.96 * ee), width = .15) +
  scale_colour_manual(values = c("OFICIAL" = "#4C78A8", "NO OFICIAL" = "#F58518")) +
  labs(title = "Media de punt_global por estrato × naturaleza", x = "Estrato", y = "Media") +
  theme(axis.text.x = element_text(angle = 20, hjust = 1))

# ---- Exportación de salidas -------------------------------------------------
exportar_tabla_tabularx(diccionario_variables(dat), 1, "diccionario_variables",
                        col_texto(c("l", "X", "p{3.3cm}", "p{3.4cm}")), "Diccionario de variables")
exportar_tabla(tabla_descriptiva, 1, "resumen_descriptivo", "Descriptivos univariados", digits = 2)
for (rc in resultados_cruces) exportar_tabla(rc$tabla, 1, rc$slug, paste("Contingencia", rc$etiqueta), digits = 2)
exportar_tabla(tabla_correlaciones, 1, "correlaciones_numericas", "Correlaciones Pearson/Spearman", digits = 4)
exportar_tabla(tabla_y_por_grupo, 1, "punt_global_por_grupos", "punt_global por factores", digits = 2)
exportar_tabla(tabla_pruebas_grupo, 1, "pruebas_comparacion_grupos", "Pruebas entre grupos", digits = 4)
exportar_tabla(tabla_cramer, 1, "cramer_v_categoricas", "V de Cramér", digits = 4)
guardar_grafico(p_hist, 1, "hist_punt_global")
guardar_grafico(p_estrato, 1, "box_violin_estrato")
guardar_grafico(p_edu, 1, "box_violin_educacion_madre", ancho = 8, alto = 4.8)
guardar_grafico(p_nat, 1, "box_violin_naturaleza_x_zona")
guardar_grafico(p_jor, 1, "box_violin_jornada")
guardar_grafico(p_edad, 1, "scatter_loess_edad")
guardar_grafico(p_hac, 1, "scatter_loess_hacinamiento")
guardar_grafico(p_int, 1, "interaccion_estrato_x_naturaleza", ancho = 7.5, alto = 4.8)
escribir_resumen_cap01(list(
  n_final = n_final, verificacion_activos = verificacion_activos, desc_num = desc_num,
  resumen_celdas_escasas = resumen_celdas_escasas, cor_con_y = cor_con_y,
  tabla_pruebas_grupo = tabla_pruebas_grupo, tabla_y_por_grupo = tabla_y_por_grupo,
  eta2_estrato = eta2_anova(dat$punt_global, dat$fami_estratovivienda)
))
message("Capítulo 1 completado. n = ", n_final)
