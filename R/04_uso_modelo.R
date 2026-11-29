#!/usr/bin/env Rscript
# R/04_uso_modelo.R — Cap. 4: predicción en perfiles (solo análisis; exportar vía utils)
# Ejecución: Rscript R/04_uso_modelo.R

options(scipen = 999, stringsAsFactors = FALSE, contrasts = c("contr.treatment", "contr.poly"))
set.seed(2026)
suppressPackageStartupMessages({
  library(dplyr); library(tibble); library(ggplot2); library(knitr); library(sandwich)
})
source("R/utils_exportacion.R")
stopifnot(file.exists("AGENTS.MD"), file.exists("outputs/modelos/modelo_final.rds"))
theme_set(tema_informe())
asegurar_dirs_cap(4L)

# ---- Carga: modelo final (M5_step) y muestra limpia --------------------------
modelo_final <- readRDS("outputs/modelos/modelo_final.rds")
dat <- readRDS("data/processed/saber11_limpio.rds")
stopifnot(inherits(modelo_final, "lm"))
vars_prohibidas <- c("punt_matematicas", "punt_lectura_critica", "punt_c_naturales",
                     "punt_sociales_ciudadanas", "punt_ingles", "desemp_ingles")
stopifnot(!any(vars_prohibidas %in% all.vars(formula(modelo_final)[[3]])))
vars_cat <- names(modelo_final$xlevels)
vars_num <- c("edad_anios", "indice_hacinamiento")
vars_expl <- c(vars_cat, vars_num)  # las 10 retenidas (+ cuadráticos vía I())
media_y <- mean(dat$punt_global)
genero_fijo <- "F"  # género fijo en los 5 perfiles → comparación ceteris paribus limpia

# ---- 1. Cinco perfiles contrastantes (gradiente P1 → P5) --------------------
# Solo niveles de modelo_final$xlevels; edad/hacinamiento dentro del rango muestral.
edu <- modelo_final$xlevels$fami_educacionmadre
perfiles <- tibble(
  perfil = paste0("P", 1:5),
  descripcion = c(
    "Rural oficial vulnerable",
    "Urbano oficial vulnerable",
    "Típico muestral",
    "Urbano oficial alto capital",
    "Urbano privado alto capital"
  ),
  cole_naturaleza     = factor(c("OFICIAL", "OFICIAL", "OFICIAL", "OFICIAL", "NO OFICIAL"),
                               levels = modelo_final$xlevels$cole_naturaleza),
  cole_area_ubicacion = factor(c("RURAL", "URBANO", "URBANO", "URBANO", "URBANO"),
                               levels = modelo_final$xlevels$cole_area_ubicacion),
  cole_jornada        = factor(c("MAÑANA", "TARDE", "MAÑANA", "COMPLETA", "COMPLETA"),
                               levels = modelo_final$xlevels$cole_jornada),
  fami_educacionmadre = factor(c(edu[1], edu[2], edu[3], edu[4], edu[5]), levels = edu),
  fami_educacionpadre = factor(c(edu[1], edu[2], edu[3], edu[4], edu[5]), levels = edu),
  estu_genero         = factor(rep(genero_fijo, 5), levels = modelo_final$xlevels$estu_genero),
  edad_anios          = c(19, 18, 17, 16.5, 16),
  indice_hacinamiento = c(3.5, 2.5, 1.75, 1.25, 1.0),
  fami_tieneinternet  = factor(c("No", "Si", "Si", "Si", "Si"),
                               levels = modelo_final$xlevels$fami_tieneinternet),
  fami_tienecomputador = factor(c("No", "No", "Si", "Si", "Si"),
                                levels = modelo_final$xlevels$fami_tienecomputador)
)
soporte <- soporte_muestral(dat, modelo_final$xlevels, vars_num)
verif <- verificar_perfiles(perfiles, modelo_final, dat, vars_cat, vars_num)
# Conteos solo de niveles efectivamente usados en los perfiles
soporte_usado <- soporte$categoricas %>%
  filter(mapply(function(v, nv) any(as.character(perfiles[[v]]) == nv), variable, nivel))

# ---- 2. Predicción: IC clásico, IP e IC robusto HC3 -------------------------
ic <- as.data.frame(predict(modelo_final, newdata = perfiles, interval = "confidence", level = 0.95))
ip <- as.data.frame(predict(modelo_final, newdata = perfiles, interval = "prediction", level = 0.95))
hc <- ic_media_hc3(modelo_final, perfiles, level = 0.95)
pred_tbl <- tibble(
  perfil = perfiles$perfil, descripcion = perfiles$descripcion,
  y_hat = ic$fit,
  ic_lwr = ic$lwr, ic_upr = ic$upr, amp_ic = ic$upr - ic$lwr,
  ic_hc3_lwr = hc$lwr, ic_hc3_upr = hc$upr, amp_ic_hc3 = hc$upr - hc$lwr,
  se_hc3 = hc$se_hc3,
  ip_lwr = ip$lwr, ip_upr = ip$upr, amp_ip = ip$upr - ip$lwr,
  razon_ip_ic = (ip$upr - ip$lwr) / (ic$upr - ic$lwr)
) %>% mutate(across(where(is.numeric), ~ round(.x, 4)))
brecha <- pred_tbl$y_hat[pred_tbl$perfil == "P5"] - pred_tbl$y_hat[pred_tbl$perfil == "P1"]
cotas <- unlist(pred_tbl[, c("ic_lwr", "ic_upr", "ic_hc3_lwr", "ic_hc3_upr", "ip_lwr", "ip_upr")])
todas_en_rango <- all(cotas >= 0 & cotas <= 500)
stopifnot(all(pred_tbl$amp_ip >= pred_tbl$amp_ic), todas_en_rango, verif$sin_extrapolacion)
cmp_amplitud <- pred_tbl %>%
  transmute(perfil, amp_ic, amp_ic_hc3, delta_amp = round(amp_ic_hc3 - amp_ic, 4),
            razon_hc3_clasico = round(amp_ic_hc3 / amp_ic, 4))

# ---- 3. Visualización limpia (IC grueso + IP delgado + media muestral) ------
p_perfiles <- grafico_perfiles_cap04(pred_tbl, media_y)

# ---- Exportación de salidas -------------------------------------------------
exportar_salidas_cap04(list(
  perfiles = perfiles, pred_tbl = pred_tbl, p_perfiles = p_perfiles,
  resumen = list(
    n = nrow(dat), perfiles = perfiles, pred_tbl = pred_tbl, brecha = brecha,
    media_muestral = media_y, genero_fijo = genero_fijo,
    vars_explicativas = vars_expl, verif = verif, soporte = soporte,
    soporte_usado = soporte_usado, todas_en_rango = todas_en_rango,
    cmp_amplitud = cmp_amplitud
  )
))
message(
  "Capítulo 4 completado. Brecha P5−P1 = ", round(brecha, 2),
  " | sin_extrapolacion = ", verif$sin_extrapolacion,
  " | cotas en [0,500] = ", todas_en_rango
)
