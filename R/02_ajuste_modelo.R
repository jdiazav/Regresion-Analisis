#!/usr/bin/env Rscript
# R/02_ajuste_modelo.R — Cap. 2 (solo análisis; exportar vía utils)
# Ejecución: Rscript R/02_ajuste_modelo.R

options(scipen = 999, stringsAsFactors = FALSE, contrasts = c("contr.treatment", "contr.poly"))
set.seed(2026)
suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(tibble); library(stringr)
  library(purrr); library(ggplot2); library(knitr)
  library(car); library(margins); library(broom)
})
source("R/utils_exportacion.R")
stopifnot(file.exists("AGENTS.MD"))
theme_set(tema_informe())
asegurar_dirs_cap(2L)

# ---- 1. Relevelado a factores de tratamiento con bases explícitas -----------
dat_raw <- readRDS("data/processed/saber11_limpio.rds")
stopifnot(nrow(dat_raw) >= 3000L, nrow(dat_raw) <= 4500L)
vars_prohibidas <- c("punt_matematicas", "punt_lectura_critica", "punt_c_naturales",
                     "punt_sociales_ciudadanas", "punt_ingles", "desemp_ingles")
stopifnot(!any(vars_prohibidas %in% names(dat_raw)))
df_modelo <- preparar_df_modelo(dat_raw)
stopifnot(all(as.integer(df_modelo$fami_tieneinternet == "Si") +
                as.integer(df_modelo$fami_tienecomputador == "Si") +
                as.integer(df_modelo$fami_tieneautomovil == "Si") +
                as.integer(df_modelo$fami_tienelavadora == "Si") == df_modelo$indice_activos))
n_estrato6 <- sum(df_modelo$fami_estratovivienda == "Estrato 6")
# Bases: Estrato 1; Ninguno/primaria incompleta; OFICIAL; URBANO; ACADÉMICO; MAÑANA; N; No; F

# ---- 2. Ajuste M1…M6 --------------------------------------------------------
fml_cat <- paste("fami_estratovivienda + cole_naturaleza + cole_area_ubicacion + cole_caracter +",
                 "cole_jornada + cole_bilingue + fami_educacionmadre + fami_educacionpadre +",
                 "estu_genero + edad_anios + indice_hacinamiento")
M1_desagregado <- lm(as.formula(paste("punt_global ~", fml_cat,
  "+ fami_tieneinternet + fami_tienecomputador + fami_tieneautomovil + fami_tienelavadora")), df_modelo)
M2_indice <- lm(as.formula(paste("punt_global ~", fml_cat, "+ indice_activos")), df_modelo)
met_m1 <- metricas_lm(M1_desagregado, "M1_desagregado", "Aditivo con 4 binarias de activos")
met_m2 <- metricas_lm(M2_indice, "M2_indice", "Aditivo con indice_activos (sin binarias)")
usa_indice <- elegir_activos(met_m1, met_m2) == "M2_indice"
ganador_activos <- if (usa_indice) "M2_indice" else "M1_desagregado"
M_base <- if (usa_indice) M2_indice else M1_desagregado
bloque_act <- if (usa_indice) "indice_activos" else
  "fami_tieneinternet + fami_tienecomputador + fami_tieneautomovil + fami_tienelavadora"
rhs_base <- paste(fml_cat, "+", bloque_act)

M_cuad_edad  <- lm(as.formula(paste("punt_global ~", rhs_base, "+ I(edad_anios^2)")), df_modelo)
M_cuad_hac   <- lm(as.formula(paste("punt_global ~", rhs_base, "+ I(indice_hacinamiento^2)")), df_modelo)
M_cuad_ambos <- lm(as.formula(paste("punt_global ~", rhs_base,
                                    "+ I(edad_anios^2) + I(indice_hacinamiento^2)")), df_modelo)
anova_edad <- anova_parcial(M_base, M_cuad_edad, "M_base vs +I(edad^2)")
anova_hac  <- anova_parcial(M_base, M_cuad_hac, "M_base vs +I(hac^2)")
anova_ambos <- anova_parcial(M_base, M_cuad_ambos, "M_base vs +ambos cuadráticos")
retiene_edad2 <- isTRUE(anova_edad$p < 0.05)
if (retiene_edad2) {
  anova_hac_cond <- anova_parcial(M_cuad_edad, M_cuad_ambos, "M_base+edad2 vs +I(hac^2)")
  retiene_hac2 <- isTRUE(anova_hac_cond$p < 0.05)
} else {
  anova_hac_cond <- anova_hac; retiene_hac2 <- isTRUE(anova_hac$p < 0.05)
}
terminos_cuad <- c(if (retiene_edad2) "I(edad_anios^2)", if (retiene_hac2) "I(indice_hacinamiento^2)")
M3_nolineal <- lm(as.formula(paste("punt_global ~", paste(c(rhs_base, terminos_cuad), collapse = " + "))),
                  df_modelo)
nota_m3 <- paste("Cuadráticos retenidos:", paste(terminos_cuad, collapse = ", "))
met_m3 <- metricas_lm(M3_nolineal, "M3_nolineal", nota_m3)

# M4 con cole_naturaleza:cole_area_ubicacion (+ candidatas evaluadas)
interacciones_candidatas <- c(
  "cole_naturaleza:cole_area_ubicacion", "cole_naturaleza:edad_anios",
  "cole_area_ubicacion:indice_hacinamiento", "cole_area_ubicacion:edad_anios"
)
M_inter <- M3_nolineal; interacciones_retenidas <- character(0); anovas_inter <- list()
for (term in interacciones_candidatas) {
  m_new <- lm(update(formula(M_inter), paste("~ . +", term)), df_modelo)
  av <- anova_parcial(M_inter, m_new, paste0("M4 bloque: +", term))
  anovas_inter[[term]] <- av
  if (isTRUE(av$p < 0.05) && !any(is.na(coef(m_new)))) {
    M_inter <- m_new; interacciones_retenidas <- c(interacciones_retenidas, term)
  }
}
M4_interacciones <- M_inter
met_m4 <- metricas_lm(M4_interacciones, "M4_interacciones",
                      paste("Interacciones retenidas:", paste(interacciones_retenidas, collapse = ", ")))

# M5_step por BIC
k_bic <- log(nobs(M4_interacciones))
M5_aic <- step(M4_interacciones, scope = list(lower = ~1, upper = formula(M4_interacciones)),
               direction = "both", k = 2, trace = 0)
M5_bic <- step(M4_interacciones, scope = list(lower = ~1, upper = formula(M4_interacciones)),
               direction = "both", k = k_bic, trace = 0)
M5_aic_bw <- step(M4_interacciones, scope = list(lower = ~1, upper = formula(M4_interacciones)),
                  direction = "backward", k = 2, trace = 0)
met_aic <- metricas_lm(M5_aic, "M5_aic_both")
met_bic <- metricas_lm(M5_bic, "M5_bic_both")
met_aic_bw <- metricas_lm(M5_aic_bw, "M5_aic_backward")
sel <- seleccionar_step(M5_aic, M5_bic, M5_aic_bw, met_aic, met_bic, met_aic_bw)
M5_step <- sel$modelo; criterio_step <- sel$criterio
met_m5 <- metricas_lm(M5_step, "M5_step", paste0("Selección step; criterio final: ", criterio_step))

# M6 log-lineal (retransformación a escala original)
M6_loglineal <- lm(update(formula(M5_step), log_punt_global ~ .), df_modelo)
y_hat_m6 <- exp(fitted(M6_loglineal)); y_obs <- df_modelo$punt_global
met_m6 <- metricas_lm(M6_loglineal, "M6_loglineal",
                      "Misma estructura que M5; métricas R2/RSE en escala original (exp)",
                      y_obs, y_hat_m6)
asim_m5 <- asimetria(residuals(M5_step)); asim_m6 <- asimetria(residuals(M6_loglineal))
rmse_m5 <- sqrt(mean(residuals(M5_step)^2)); rmse_m6_orig <- sqrt(mean((y_obs - y_hat_m6)^2))
elige_log <- abs(asim_m6) < abs(asim_m5) - 0.05 && met_m6$R2 >= met_m5$R2 - 0.01 &&
  rmse_m6_orig <= rmse_m5 * 1.02
modelo_final <- if (elige_log) M6_loglineal else M5_step
id_final <- if (elige_log) "M6_loglineal" else "M5_step"
respuesta_transf <- if (elige_log) "log" else "identidad"
met_final <- if (elige_log) met_m6 else met_m5
razon_final <- sprintf(
  "Se conserva escala lineal (M5): R2=%.4f vs R2_retransf M6=%.4f; |asim| M5=%.3f vs M6=%.3f; RMSE M5=%.2f vs M6_orig=%.2f. El log no mejora de forma material el ajuste retransformado.",
  met_m5$R2, met_m6$R2, abs(asim_m5), abs(asim_m6), rmse_m5, rmse_m6_orig)
stopifnot(!any(is.na(coef(modelo_final))))

# ---- 3. Comparación de modelos y F parciales --------------------------------
tabla_comparativa <- bind_rows(met_m1, met_m2, met_m3, met_m4, met_m5, met_m6) %>%
  mutate(across(where(is.numeric), ~ round(.x, 6)))
tabla_anovas <- bind_rows(
  anova_edad, anova_hac, anova_ambos, anova_hac_cond, bind_rows(anovas_inter),
  anova_parcial(M3_nolineal, M4_interacciones, "M3 vs M4 (interacciones)"),
  tryCatch(anova_parcial(M5_step, M4_interacciones, "M5 vs M4 (step vs completo)"),
           error = function(e) tibble(comparacion = "M5 vs M4 [no anidados]",
             rss_reducido = NA_real_, rss_completo = NA_real_, df_diff = NA_real_,
             F = NA_real_, p = NA_real_))
)

# ---- 4. Diagnóstico de M5_step ----------------------------------------------
sum_final <- summary(modelo_final)
anova_tipo2 <- car::Anova(modelo_final, type = 2)
ic_final <- confint(modelo_final, level = 0.95)
coef_tbl <- broom::tidy(modelo_final, conf.int = TRUE) %>%
  rename(termino = term, estimador = estimate, ee = std.error, t = statistic,
         p = p.value, ic_inf = conf.low, ic_sup = conf.high)
anova_tbl <- as.data.frame(anova(modelo_final)) %>% rownames_to_column("termino") %>% as_tibble()
names(anova_tbl) <- make.names(names(anova_tbl))
anova2_df <- as.data.frame(anova_tipo2) %>% rownames_to_column("termino") %>% as_tibble()
names(anova2_df) <- make.names(names(anova2_df))
ag <- anova(lm(update(formula(modelo_final), . ~ 1), data = model.frame(modelo_final)), modelo_final)
sc_modelo <- ag$RSS[1] - ag$RSS[2]; sc_res <- ag$RSS[2]; sc_total <- ag$RSS[1]
gl_modelo <- ag$Df[2]; gl_res <- ag$Res.Df[2]; f0 <- ag$F[2]; p_global <- ag$`Pr(>F)`[2]

# AME (margins) para edad_anios e indice_hacinamiento
ame_sum <- summary(margins::margins(modelo_final, variables = c("edad_anios", "indice_hacinamiento")))
ame_tbl <- tibble(variable = as.character(ame_sum$factor), ame = as.numeric(ame_sum$AME),
                  ee = as.numeric(ame_sum$SE), p = as.numeric(ame_sum$p),
                  ic_inf = as.numeric(ame_sum$lower), ic_sup = as.numeric(ame_sum$upper))
coefs_ns <- coef_tbl %>% filter(termino != "(Intercept)", p >= 0.05) %>% pull(termino)
col_p2 <- names(anova2_df)[grepl("^Pr", names(anova2_df))][1]
factores_ns <- anova2_df %>% filter(termino != "Residuals", .data[[col_p2]] >= 0.05) %>% pull(termino)
fml_final_chr <- paste(deparse(formula(modelo_final)), collapse = " ")
prohibidas_en_modelo <- any(vapply(vars_prohibidas, function(v)
  grepl(v, fml_final_chr, fixed = TRUE), logical(1)))
interpretaciones <- interpretaciones_m5(modelo_final, df_modelo, n_estrato6, interacciones_retenidas)

# ---- 5. Gráficas del modelo final -------------------------------------------
figs <- graficos_cap02(modelo_final, df_modelo, coef_tbl)

# ---- Exportación de salidas -------------------------------------------------
exportar_salidas_cap02(list(
  tabla_comparativa = tabla_comparativa, tabla_anovas = tabla_anovas,
  coef_tbl = coef_tbl, anova_tbl = anova_tbl, anova2_df = anova2_df, ame_tbl = ame_tbl,
  p_coef = figs$p_coef, p_edad = figs$p_edad, coef_plot_df = figs$coef_plot_df,
  modelo_final = modelo_final,
  modelos_candidatos = list(
    M1_desagregado = M1_desagregado, M2_indice = M2_indice, M3_nolineal = M3_nolineal,
    M4_interacciones = M4_interacciones, M5_step = M5_step, M6_loglineal = M6_loglineal,
    M5_aic_both = M5_aic, M5_bic_both = M5_bic, M5_aic_backward = M5_aic_bw,
    df_modelo = df_modelo,
    meta = list(ganador_activos = ganador_activos, usa_indice = usa_indice,
                terminos_cuadraticos = terminos_cuad, interacciones_retenidas_m4 = interacciones_retenidas,
                criterio_step = criterio_step, modelo_final_id = id_final,
                respuesta_transformacion = respuesta_transf, razon_seleccion = razon_final,
                seed = 2026L, n = nrow(df_modelo))
  ),
  resumen = list(
    n = nrow(df_modelo), n_estrato6 = n_estrato6, tabla_comparativa = tabla_comparativa,
    ganador_activos = ganador_activos, usa_indice = usa_indice, met_m1 = met_m1, met_m2 = met_m2,
    retiene_edad2 = retiene_edad2, retiene_hac2 = retiene_hac2, anova_edad = anova_edad,
    anova_hac_cond = anova_hac_cond, nota_m3 = nota_m3,
    interacciones_candidatas = interacciones_candidatas,
    interacciones_retenidas = interacciones_retenidas,
    anovas_inter = bind_rows(anovas_inter), criterio_step = criterio_step,
    fml_m5_chr = paste(deparse(formula(M5_step)), collapse = " "),
    fml_m6_chr = paste(deparse(formula(M6_loglineal)), collapse = " "),
    fml_final_chr = fml_final_chr, met_m5 = met_m5, met_m6 = met_m6, met_final = met_final,
    met_aic = met_aic, met_bic = met_bic, met_aic_bw = met_aic_bw,
    rmse_m5 = rmse_m5, rmse_m6_orig = rmse_m6_orig, asim_m5 = asim_m5, asim_m6 = asim_m6,
    elige_log = elige_log, id_final = id_final, respuesta_transf = respuesta_transf,
    razon_final = razon_final, modelo_final = modelo_final,
    sc_modelo = sc_modelo, sc_res = sc_res, sc_total = sc_total,
    gl_modelo = gl_modelo, gl_res = gl_res, f0 = f0, p_global = p_global,
    sum_final = sum_final, anova_tipo2 = anova_tipo2, ic_final = ic_final,
    coefs_ns = coefs_ns, factores_ns = factores_ns, ame_tbl = ame_tbl, efectos_pct = NULL,
    interpretaciones = interpretaciones, tabla_anovas = tabla_anovas,
    prohibidas_en_modelo = prohibidas_en_modelo
  )
))
message("Capítulo 2 completado. Modelo final: ", id_final, " | R2=", round(met_final$R2, 3),
        " | k=", met_final$k)
