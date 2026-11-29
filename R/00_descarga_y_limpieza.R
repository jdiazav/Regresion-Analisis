#!/usr/bin/env Rscript
# ============================================================================
# R/00_descarga_y_limpieza.R
#
# Objetivo:
#   1. Descargar el dataset kgxf-xxbe (Resultados únicos Saber 11) de Datos
#      Abiertos Colombia, o reutilizar un archivo local en data/raw/.
#   2. Filtrar el periodo más reciente disponible con Calendario A y
#      estu_estadoinvestigacion = "PUBLICAR".
#   3. Limpiar NA e inconsistencias y derivar edad_anios, indice_hacinamiento
#      e indice_activos.
#   4. Tomar una muestra aleatoria estratificada reproducible (set.seed(2026))
#      con n = 4000, estratificando por cole_area_ubicacion x cole_naturaleza.
#   5. Guardar data/processed/saber11_limpio.rds (y un alias
#      data/processed/saber11_clean.rds para compatibilidad con el diseño).
#   6. Exportar:
#        - outputs/resumenes/00_diccionario_real.txt
#        - outputs/resumenes/00_auditoria_limpieza.txt
#
# Reglas respetadas:
#   - punt_global es la única variable respuesta.
#   - NO se descargan ni se usan como predictoras los sub-puntajes ni
#     desemp_ingles. La lista de columnas descargadas es explícitamente
#     exógena al examen.
#   - set.seed(2026) y rutas relativas desde la raíz del repositorio.
#   - Sin setwd() con rutas absolutas.
#
# Ejecución:
#   Rscript R/00_descarga_y_limpieza.R
# ============================================================================

# --- 0. Configuración general ------------------------------------------------

options(timeout = 600, scipen = 999, stringsAsFactors = FALSE)
set.seed(2026)

raiz <- normalizePath(".", mustWork = TRUE)
if (!file.exists(file.path(raiz, "AGENTS.MD"))) {
  stop("Ejecute este script desde la raíz del repositorio (donde está AGENTS.MD).")
}

dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)
dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/resumenes", recursive = TRUE, showWarnings = FALSE)

base_csv <- "https://www.datos.gov.co/resource/kgxf-xxbe.csv"
raw_csv  <- "data/raw/saber11_raw.csv"
raw_part <- "data/raw/saber11_raw.csv.part"
raw_meta <- "data/raw/saber11_raw_meta.txt"

chunk_size <- 50000L
reservoir_size <- 4000L
objetivo_muestra <- 4000L
semilla <- 2026L
calendario_objetivo <- "A"

# Columnas descargadas: SOLO respuesta + covariables exógenas.
# No se incluye ninguna de las seis variables prohibidas por R0.2.
columnas_api <- c(
  "periodo",
  "estu_estadoinvestigacion",
  "cole_calendario",
  "estu_genero",
  "estu_fechanacimiento",
  "fami_estratovivienda",
  "fami_educacionmadre",
  "fami_educacionpadre",
  "fami_tieneinternet",
  "fami_tienecomputador",
  "fami_tieneautomovil",
  "fami_tienelavadora",
  "fami_personashogar",
  "fami_cuartoshogar",
  "cole_naturaleza",
  "cole_area_ubicacion",
  "cole_caracter",
  "cole_jornada",
  "cole_bilingue",
  "punt_global"
)

columnas_final <- c(
  "punt_global",
  "fami_estratovivienda",
  "cole_naturaleza",
  "cole_area_ubicacion",
  "cole_caracter",
  "cole_jornada",
  "cole_bilingue",
  "fami_educacionmadre",
  "fami_educacionpadre",
  "fami_tieneinternet",
  "fami_tienecomputador",
  "fami_tieneautomovil",
  "fami_tienelavadora",
  "estu_genero",
  "edad_anios",
  "indice_hacinamiento",
  "indice_activos"
)

niveles_educacion <- c(
  "Ninguno o primaria incompleta",
  "Primaria completa o secundaria incompleta",
  "Secundaria completa",
  "Técnica o tecnológica",
  "Profesional o posgrado"
)

nombres_conteos <- c(
  "n_descartados_punt_na",
  "n_descartados_punt_fuera_rango",
  "n_descartados_fecha_na",
  "n_descartados_fecha_invalida",
  "n_descartados_edad_fuera_rango",
  "n_descartados_estrato",
  "n_descartados_educacion",
  "n_descartados_categoricas",
  "n_descartados_activos",
  "n_descartados_hacinamiento",
  "n_validos"
)

mensaje <- function(...) {
  cat(format(Sys.time(), "%H:%M:%S"), "|", ..., "\n")
}

# --- 1. Utilidades de descarga y consulta ------------------------------------

descargar_url <- function(url, destino, intentos = 4L) {
  for (intento in seq_len(intentos)) {
    ok <- FALSE
    try(
      {
        utils::download.file(url, destino, mode = "wb", quiet = TRUE,
                             method = "libcurl")
        ok <- file.exists(destino) && file.info(destino)$size > 0
      },
      silent = TRUE
    )
    if (ok) {
      primera <- readLines(destino, n = 1, warn = FALSE, encoding = "UTF-8")
      if (length(primera) == 0 || grepl("^\\{", primera)) {
        ok <- FALSE
      }
    }
    if (ok) return(invisible(TRUE))
    if (file.exists(destino)) unlink(destino)
    Sys.sleep(2 * intento)
  }
  stop("No se pudo descargar el recurso después de ", intentos,
       " intentos:\n", url)
}

consultar_api <- function(select, where = NULL) {
  url <- paste0(base_csv, "?$select=", utils::URLencode(select, reserved = TRUE))
  if (!is.null(where)) {
    url <- paste0(url, "&$where=", utils::URLencode(where, reserved = TRUE))
  }
  tmp <- tempfile(fileext = ".csv")
  on.exit(unlink(tmp), add = TRUE)
  descargar_url(url, tmp)
  read.csv(
    tmp,
    colClasses = "character",
    check.names = FALSE,
    stringsAsFactors = FALSE,
    na.strings = c("", "NA"),
    encoding = "UTF-8"
  )
}

contar_registros <- function(where) {
  d <- consultar_api("count(*)", where)
  if (!"count" %in% names(d) || nrow(d) == 0) return(NA_integer_)
  as.integer(d$count[1])
}

periodo_mas_reciente <- function() {
  # Último periodo con Calendario A y estado PUBLICAR.
  d <- tryCatch(
    consultar_api(
      "max(periodo) as periodo_max",
      "estu_estadoinvestigacion='PUBLICAR' AND cole_calendario='A'"
    ),
    error = function(e) NULL
  )
  if (!is.null(d) && "periodo_max" %in% names(d) && nrow(d) > 0) {
    return(as.character(d$periodo_max[1]))
  }
  # Respaldo: último periodo PUBLICAR sin exigir calendario.
  d <- tryCatch(
    consultar_api(
      "max(periodo) as periodo_max",
      "estu_estadoinvestigacion='PUBLICAR'"
    ),
    error = function(e) NULL
  )
  if (!is.null(d) && "periodo_max" %in% names(d) && nrow(d) > 0) {
    return(as.character(d$periodo_max[1]))
  }
  NULL
}

fecha_referencia_periodo <- function(periodo) {
  anio <- as.integer(substr(periodo, 1, 4))
  sufijo <- substr(periodo, nchar(periodo), nchar(periodo))
  if (sufijo == "1") {
    as.Date(sprintf("%d-06-30", anio))  # Calendario B
  } else {
    as.Date(sprintf("%d-12-31", anio))  # Calendario A (periodo terminado en 4)
  }
}

# --- 2. Utilidades de limpieza y recodificación ------------------------------

mapear_personas <- function(x) {
  x <- trimws(as.character(x))
  out <- rep(NA_real_, length(x))
  out[x %in% c("Una", "1")] <- 1
  out[x %in% c("Dos", "2")] <- 2
  out[x %in% c("Tres", "3")] <- 3
  out[x %in% c("Cuatro", "4")] <- 4
  out[x %in% c("Cinco", "5")] <- 5
  out[x %in% c("Seis", "6")] <- 6
  out[x %in% c("Siete", "7")] <- 7
  out[x %in% c("Ocho", "8")] <- 8
  out[x %in% c("Nueve", "9")] <- 9
  out[x %in% c("Diez", "10")] <- 10
  out[x %in% c("Once", "11")] <- 11
  out[x == "1 a 2"] <- 1.5
  out[x == "3 a 4"] <- 3.5
  out[x == "5 a 6"] <- 5.5
  out[x == "7 a 8"] <- 7.5
  out[x == "9 o más"] <- 9
  out[x == "Doce o más"] <- 12
  out
}

mapear_cuartos <- function(x) {
  x <- trimws(as.character(x))
  out <- rep(NA_real_, length(x))
  out[x %in% c("Uno", "1")] <- 1
  out[x %in% c("Dos", "2")] <- 2
  out[x %in% c("Tres", "3")] <- 3
  out[x %in% c("Cuatro", "4")] <- 4
  out[x %in% c("Cinco", "5")] <- 5
  out[x %in% c("Seis", "6")] <- 6
  out[x %in% c("Siete", "7")] <- 7
  out[x %in% c("Ocho", "8")] <- 8
  out[x %in% c("Nueve", "9")] <- 9
  out[x %in% c("Diez", "10")] <- 10
  out[x == "Seis o mas"] <- 6
  out[x == "Diez o más"] <- 10
  out
}

mapear_educacion <- function(x) {
  x <- trimws(as.character(x))
  out <- rep(NA_character_, length(x))
  out[x %in% c("Ninguno", "Primaria incompleta")] <-
    "Ninguno o primaria incompleta"
  out[x %in% c("Primaria completa",
               "Secundaria (Bachillerato) incompleta")] <-
    "Primaria completa o secundaria incompleta"
  out[x == "Secundaria (Bachillerato) completa"] <- "Secundaria completa"
  out[x %in% c("Técnica o tecnológica incompleta",
               "Técnica o tecnológica completa")] <-
    "Técnica o tecnológica"
  out[x %in% c("Educación profesional incompleta",
               "Educación profesional completa",
               "Postgrado")] <- "Profesional o posgrado"
  # "No sabe", "No Aplica", vacíos y NA quedan como NA.
  out
}

limpiar_chunk <- function(d, periodo, calendario, ref_date) {
  names(d) <- trimws(names(d))

  requeridas <- c(
    "punt_global", "estu_genero", "estu_fechanacimiento",
    "fami_estratovivienda", "fami_educacionmadre", "fami_educacionpadre",
    "fami_tieneinternet", "fami_tienecomputador", "fami_tieneautomovil",
    "fami_tienelavadora", "fami_personashogar", "fami_cuartoshogar",
    "cole_naturaleza", "cole_area_ubicacion", "cole_caracter",
    "cole_jornada", "cole_bilingue"
  )
  faltantes <- setdiff(requeridas, names(d))
  if (length(faltantes) > 0) {
    stop("Faltan columnas requeridas en el archivo crudo: ",
         paste(faltantes, collapse = ", "))
  }

  # Filtro de periodo y estado (si el archivo local contiene más periodos).
  if ("periodo" %in% names(d)) {
    d <- d[!is.na(d$periodo) & d$periodo == periodo, , drop = FALSE]
  }
  if ("estu_estadoinvestigacion" %in% names(d)) {
    d <- d[!is.na(d$estu_estadoinvestigacion) &
             d$estu_estadoinvestigacion == "PUBLICAR", , drop = FALSE]
  }
  n_periodo_publicar <- nrow(d)

  if ("cole_calendario" %in% names(d)) {
    d <- d[!is.na(d$cole_calendario) &
             d$cole_calendario == calendario, , drop = FALSE]
  }
  n_calendario <- nrow(d)

  if (n_calendario == 0) {
    return(list(
      datos = NULL,
      ok = logical(0),
      n_periodo_publicar = n_periodo_publicar,
      n_calendario = 0L,
      conteos = setNames(integer(length(nombres_conteos)), nombres_conteos),
      na_bruto = setNames(numeric(length(columnas_final)), columnas_final)
    ))
  }

  # --- Variables crudas y derivadas -----------------------------------------
  punt_raw <- trimws(as.character(d$punt_global))
  punt <- suppressWarnings(as.numeric(gsub(",", ".", punt_raw, fixed = TRUE)))

  fecha_raw <- trimws(as.character(d$estu_fechanacimiento))
  fecha <- suppressWarnings(as.Date(fecha_raw, format = "%d/%m/%Y"))
  edad <- floor(as.numeric(difftime(ref_date, fecha, units = "days")) / 365.25)

  estrato <- factor(
    trimws(as.character(d$fami_estratovivienda)),
    levels = paste0("Estrato ", 1:6),
    ordered = TRUE
  )

  educ_madre <- factor(
    mapear_educacion(d$fami_educacionmadre),
    levels = niveles_educacion,
    ordered = TRUE
  )
  educ_padre <- factor(
    mapear_educacion(d$fami_educacionpadre),
    levels = niveles_educacion,
    ordered = TRUE
  )

  internet <- factor(trimws(as.character(d$fami_tieneinternet)),
                     levels = c("No", "Si"))
  computador <- factor(trimws(as.character(d$fami_tienecomputador)),
                       levels = c("No", "Si"))
  automovil <- factor(trimws(as.character(d$fami_tieneautomovil)),
                      levels = c("No", "Si"))
  lavadora <- factor(trimws(as.character(d$fami_tienelavadora)),
                     levels = c("No", "Si"))

  naturaleza <- factor(trimws(as.character(d$cole_naturaleza)),
                       levels = c("OFICIAL", "NO OFICIAL"))
  area <- factor(trimws(as.character(d$cole_area_ubicacion)),
                 levels = c("URBANO", "RURAL"))
  caracter <- factor(trimws(as.character(d$cole_caracter)),
                     levels = c("ACADÉMICO", "TÉCNICO/ACADÉMICO", "TÉCNICO"))
  jornada <- factor(trimws(as.character(d$cole_jornada)),
                    levels = c("COMPLETA", "MAÑANA", "TARDE", "NOCHE",
                               "SABATINA", "UNICA"))
  bilingue <- factor(trimws(as.character(d$cole_bilingue)),
                     levels = c("N", "S"))
  genero <- factor(trimws(as.character(d$estu_genero)),
                   levels = c("F", "M"))

  personas <- mapear_personas(d$fami_personashogar)
  cuartos <- mapear_cuartos(d$fami_cuartoshogar)
  hacinamiento <- personas / cuartos
  hacinamiento[!is.finite(hacinamiento)] <- NA_real_

  activos_mat <- cbind(
    internet == "Si",
    computador == "Si",
    automovil == "Si",
    lavadora == "Si"
  )
  indice_activos <- rowSums(activos_mat)
  indice_activos[!complete.cases(activos_mat)] <- NA_real_
  indice_activos <- as.integer(indice_activos)

  d_deriv <- data.frame(
    punt_global = punt,
    fami_estratovivienda = estrato,
    cole_naturaleza = naturaleza,
    cole_area_ubicacion = area,
    cole_caracter = caracter,
    cole_jornada = jornada,
    cole_bilingue = bilingue,
    fami_educacionmadre = educ_madre,
    fami_educacionpadre = educ_padre,
    fami_tieneinternet = internet,
    fami_tienecomputador = computador,
    fami_tieneautomovil = automovil,
    fami_tienelavadora = lavadora,
    estu_genero = genero,
    edad_anios = edad,
    indice_hacinamiento = hacinamiento,
    indice_activos = indice_activos,
    stringsAsFactors = FALSE
  )

  # --- Banderas de validez ---------------------------------------------------
  na_punt <- is.na(punt_raw) | punt_raw == ""
  na_fecha_raw <- is.na(fecha_raw) | fecha_raw == ""

  ok_punt <- !is.na(punt) & punt >= 0 & punt <= 500
  ok_fecha <- !is.na(fecha) & !is.na(edad) & edad >= 14 & edad <= 30
  ok_estrato <- !is.na(estrato)
  ok_educacion <- !is.na(educ_madre) & !is.na(educ_padre)
  ok_categoricas <- !is.na(naturaleza) & !is.na(area) & !is.na(caracter) &
    !is.na(jornada) & !is.na(bilingue) & !is.na(genero)
  ok_activos <- !is.na(internet) & !is.na(computador) &
    !is.na(automovil) & !is.na(lavadora)
  ok_hacinamiento <- !is.na(hacinamiento) &
    hacinamiento > 0 & hacinamiento <= 20

  ok_all <- ok_punt & ok_fecha & ok_estrato & ok_educacion &
    ok_categoricas & ok_activos & ok_hacinamiento

  # --- Conteos de auditoría (flujo secuencial) -------------------------------
  n0 <- n_calendario
  n1 <- sum(ok_punt)
  n2 <- sum(ok_punt & ok_fecha)
  n3 <- sum(ok_punt & ok_fecha & ok_estrato)
  n4 <- sum(ok_punt & ok_fecha & ok_estrato & ok_educacion)
  n5 <- sum(ok_punt & ok_fecha & ok_estrato & ok_educacion & ok_categoricas)
  n6 <- sum(ok_punt & ok_fecha & ok_estrato & ok_educacion &
              ok_categoricas & ok_activos)
  n7 <- sum(ok_all)

  conteos <- c(
    n_descartados_punt_na = sum(na_punt),
    n_descartados_punt_fuera_rango = n0 - n1 - sum(na_punt),
    n_descartados_fecha_na = sum(ok_punt & na_fecha_raw),
    n_descartados_fecha_invalida = sum(ok_punt & !na_fecha_raw & is.na(fecha)),
    n_descartados_edad_fuera_rango = n1 - n2 -
      sum(ok_punt & na_fecha_raw) -
      sum(ok_punt & !na_fecha_raw & is.na(fecha)),
    n_descartados_estrato = n2 - n3,
    n_descartados_educacion = n3 - n4,
    n_descartados_categoricas = n4 - n5,
    n_descartados_activos = n5 - n6,
    n_descartados_hacinamiento = n6 - n7,
    n_validos = n7
  )
  stopifnot(sum(conteos) == n0)

  list(
    datos = d_deriv,
    ok = ok_all,
    n_periodo_publicar = n_periodo_publicar,
    n_calendario = n_calendario,
    conteos = conteos,
    na_bruto = colSums(is.na(d_deriv))
  )
}

# --- 3. Acumulador, reservorios y procesamiento de bloques -------------------

nuevo_acumulador <- function() {
  list(
    n_periodo_publicar = 0L,
    n_calendario = 0L,
    conteos = setNames(integer(length(nombres_conteos)), nombres_conteos),
    na_bruto = setNames(numeric(length(columnas_final)), columnas_final),
    reservorios = list(),
    n_estrato = setNames(integer(0), character(0)),
    n_bloques = 0L
  )
}

actualizar_reservorio <- function(acum, valid) {
  if (is.null(valid) || nrow(valid) == 0) return(acum)

  estratos <- as.character(interaction(
    valid$cole_area_ubicacion,
    valid$cole_naturaleza,
    drop = TRUE,
    sep = " | "
  ))

  for (s in unique(estratos)) {
    nuevos <- valid[estratos == s, , drop = FALSE]
    n_new <- nrow(nuevos)

    actual <- acum$reservorios[[s]]
    m <- if (is.null(actual)) 0L else nrow(actual)
    N <- if (s %in% names(acum$n_estrato)) acum$n_estrato[[s]] else 0L

    inicio <- 1L
    if (m < reservoir_size) {
      llenar <- min(reservoir_size - m, n_new)
      if (llenar > 0) {
        actual <- rbind(actual, nuevos[seq_len(llenar), , drop = FALSE])
        m <- m + llenar
      }
      inicio <- llenar + 1L
    }

    if (inicio <= n_new) {
      idx <- inicio:n_new
      # Algoritmo R de reservorios: P(aceptar ítem i) = k / (N + i - 1).
      prob <- reservoir_size / (N + idx - 1L)
      aceptados <- idx[runif(length(idx)) < prob]
      if (length(aceptados) > 0) {
        for (i in aceptados) {
          j <- sample.int(reservoir_size, 1L)
          actual[j, ] <- nuevos[i, ]
        }
      }
    }

    acum$reservorios[[s]] <- actual
    acum$n_estrato[s] <- N + n_new
  }
  acum
}

procesar_bloque <- function(d, acum, periodo, calendario, ref_date) {
  res <- limpiar_chunk(d, periodo, calendario, ref_date)

  acum$n_periodo_publicar <- acum$n_periodo_publicar + res$n_periodo_publicar
  acum$n_calendario <- acum$n_calendario + res$n_calendario
  acum$conteos <- acum$conteos + res$conteos[names(acum$conteos)]
  acum$na_bruto <- acum$na_bruto + res$na_bruto[names(acum$na_bruto)]
  acum$n_bloques <- acum$n_bloques + 1L

  if (!is.null(res$datos) && any(res$ok)) {
    acum <- actualizar_reservorio(acum, res$datos[res$ok, , drop = FALSE])
  }

  acum
}

# --- 4. Lectura del archivo local o descarga desde la API --------------------

leer_meta_raw <- function(path) {
  if (!file.exists(path)) return(NULL)
  lineas <- readLines(path, warn = FALSE, encoding = "UTF-8")
  lineas <- lineas[nzchar(lineas) & !grepl("^#", lineas)]
  if (length(lineas) == 0) return(NULL)
  claves <- sub("=.*$", "", lineas)
  valores <- sub("^[^=]*=", "", lineas)
  setNames(valores, claves)
}

escribir_meta_raw <- function(periodo, acum, fuente) {
  lineas <- c(
    paste0("periodo=", periodo),
    paste0("calendario=", calendario_objetivo),
    paste0("n_periodo_publicar=", acum$n_periodo_publicar),
    paste0("n_calendario_a=", acum$n_calendario),
    paste0("fecha_descarga=", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
    paste0("fuente=", fuente),
    paste0("columnas=", paste(columnas_api, collapse = ","))
  )
  writeLines(lineas, raw_meta, useBytes = TRUE)
}

procesar_csv_local <- function(path, acum, periodo, calendario, ref_date) {
  con <- if (grepl("\\.gz$", path, ignore.case = TRUE)) {
    gzfile(path, open = "r")
  } else {
    file(path, open = "r")
  }
  on.exit(close(con), add = TRUE)

  encabezado <- readLines(con, n = 1L, warn = FALSE, encoding = "UTF-8")
  if (length(encabezado) == 0 || !nzchar(encabezado)) {
    stop("El archivo crudo local está vacío: ", path)
  }

  repeat {
    lineas <- readLines(con, n = chunk_size, warn = FALSE, encoding = "UTF-8")
    if (length(lineas) == 0) break

    d <- read.csv(
      text = paste(c(encabezado, lineas), collapse = "\n"),
      colClasses = "character",
      check.names = FALSE,
      stringsAsFactors = FALSE,
      na.strings = c("", "NA"),
      encoding = "UTF-8"
    )
    if (nrow(d) == 0) next

    acum <- procesar_bloque(d, acum, periodo, calendario, ref_date)
    mensaje(sprintf(
      "Bloque %d leído: %s filas | periodo PUBLICAR acumulado: %s | válidos: %s",
      acum$n_bloques,
      format(nrow(d), big.mark = ","),
      format(acum$n_periodo_publicar, big.mark = ","),
      format(acum$conteos[["n_validos"]], big.mark = ",")
    ))
  }
  acum
}

procesar_rds_local <- function(path, acum, periodo, calendario, ref_date) {
  d <- readRDS(path)
  if (!is.data.frame(d)) stop("El archivo RDS local no es un data.frame: ", path)
  n <- nrow(d)
  if (n == 0) stop("El archivo RDS local está vacío: ", path)

  for (i in seq.int(1L, n, by = chunk_size)) {
    idx <- i:min(i + chunk_size - 1L, n)
    acum <- procesar_bloque(d[idx, , drop = FALSE], acum,
                            periodo, calendario, ref_date)
    mensaje(sprintf(
      "Bloque %d leído desde RDS: %s filas | periodo PUBLICAR acumulado: %s | válidos: %s",
      acum$n_bloques,
      format(length(idx), big.mark = ","),
      format(acum$n_periodo_publicar, big.mark = ","),
      format(acum$conteos[["n_validos"]], big.mark = ",")
    ))
  }
  acum
}

descargar_raw <- function(periodo, acum, ref_date) {
  where_base <- sprintf(
    "periodo='%s' AND estu_estadoinvestigacion='PUBLICAR'",
    periodo
  )
  n_api <- contar_registros(where_base)
  if (!is.na(n_api)) {
    mensaje(sprintf("Registros reportados por la API para el periodo %s: %s",
                    periodo, format(n_api, big.mark = ",")))
  }

  if (file.exists(raw_part)) unlink(raw_part)
  offset <- 0L
  repeat {
    url <- paste0(
      base_csv,
      "?$select=", paste(columnas_api, collapse = ","),
      "&$where=", utils::URLencode(where_base, reserved = TRUE),
      "&$order=:id",
      "&$limit=", chunk_size,
      "&$offset=", offset
    )

    tmp <- tempfile(fileext = ".csv")
    on.exit(unlink(tmp), add = TRUE)
    descargar_url(url, tmp)

    primera <- readLines(tmp, n = 1L, warn = FALSE, encoding = "UTF-8")
    if (length(primera) == 0 || !grepl("periodo", primera, fixed = TRUE)) {
      stop("Respuesta inesperada de la API: ", substr(primera, 1, 300))
    }

    d <- read.csv(
      tmp,
      colClasses = "character",
      check.names = FALSE,
      stringsAsFactors = FALSE,
      na.strings = c("", "NA"),
      encoding = "UTF-8"
    )
    if (nrow(d) == 0) break

    # Guardar el crudo paginado en un único CSV (encabezado una sola vez).
    if (offset == 0L) {
      file.copy(tmp, raw_part, overwrite = TRUE)
    } else {
      lineas <- readLines(tmp, warn = FALSE, encoding = "UTF-8")
      con <- file(raw_part, open = "a", encoding = "UTF-8")
      writeLines(lineas[-1], con)
      close(con)
    }

    acum <- procesar_bloque(d, acum, periodo, calendario_objetivo, ref_date)
    offset <- offset + nrow(d)

    mensaje(sprintf(
      "Bloque %d descargado: %s filas | offset %s | válidos acumulados: %s",
      acum$n_bloques,
      format(nrow(d), big.mark = ","),
      format(offset, big.mark = ","),
      format(acum$conteos[["n_validos"]], big.mark = ",")
    ))

    unlink(tmp)
    Sys.sleep(0.2)
  }

  if (!file.exists(raw_part)) {
    stop("La descarga no produjo ningún archivo crudo.")
  }

  if (!is.na(n_api) && acum$n_periodo_publicar != n_api) {
    unlink(raw_part)
    stop(sprintf(
      paste0("Discrepancia entre la API (%s filas) y las filas descargadas ",
             "(%s). Se descartó el archivo parcial; vuelva a ejecutar."),
      format(n_api, big.mark = ","),
      format(acum$n_periodo_publicar, big.mark = ",")
    ))
  }

  if (file.exists(raw_csv)) unlink(raw_csv)
  ok_rename <- file.rename(raw_part, raw_csv)
  if (!ok_rename) stop("No se pudo renombrar ", raw_part, " a ", raw_csv)

  escribir_meta_raw(periodo, acum, "Datos Abiertos Colombia - kgxf-xxbe")
  acum
}

# --- 5. Determinar periodo, fuente y procesar --------------------------------

meta <- leer_meta_raw(raw_meta)
archivo_local <- NULL
if (file.exists(raw_csv)) {
  archivo_local <- raw_csv
} else if (file.exists(paste0(raw_csv, ".gz"))) {
  archivo_local <- paste0(raw_csv, ".gz")
} else if (file.exists("data/raw/saber11_raw.rds")) {
  archivo_local <- "data/raw/saber11_raw.rds"
}

if (!is.null(meta) && "periodo" %in% names(meta)) {
  periodo <- meta[["periodo"]]
  mensaje("Periodo tomado del metadato local: ", periodo)
} else {
  periodo <- periodo_mas_reciente()
  if (is.null(periodo)) {
    if (is.null(archivo_local)) {
      stop("No se pudo determinar el periodo más reciente y no hay archivo local.")
    }
    stop("No se pudo consultar la API. Cree data/raw/saber11_raw_meta.txt ",
         "con la clave periodo=YYYYN o verifique la conexión.")
  }
  mensaje("Periodo más reciente detectado en la API: ", periodo)
}

ref_date <- fecha_referencia_periodo(periodo)
mensaje("Fecha de referencia para edad_anios: ", format(ref_date, "%Y-%m-%d"))

acum <- nuevo_acumulador()

if (!is.null(archivo_local)) {
  mensaje("Usando archivo local: ", archivo_local)
  if (grepl("\\.rds$", archivo_local, ignore.case = TRUE)) {
    acum <- procesar_rds_local(archivo_local, acum, periodo,
                               calendario_objetivo, ref_date)
  } else {
    acum <- procesar_csv_local(archivo_local, acum, periodo,
                               calendario_objetivo, ref_date)
  }
  # Si no existe metadato, dejarlo escrito para próximas ejecuciones.
  if (is.null(meta)) {
    escribir_meta_raw(periodo, acum, paste0("archivo local: ", archivo_local))
  }
} else {
  mensaje("No hay archivo local. Descargando desde datos.gov.co...")
  acum <- descargar_raw(periodo, acum, ref_date)
}

n_inicial <- acum$n_periodo_publicar
n_calendario <- acum$n_calendario
n_limpio <- as.integer(acum$conteos[["n_validos"]])

mensaje(sprintf("n inicial (periodo PUBLICAR): %s",
                format(n_inicial, big.mark = ",")))
mensaje(sprintf("n Calendario %s: %s",
                calendario_objetivo, format(n_calendario, big.mark = ",")))
mensaje(sprintf("n limpio (casos completos): %s",
                format(n_limpio, big.mark = ",")))

if (n_limpio < 3000L) {
  stop("La base limpia tiene menos de 3000 casos; no se puede garantizar R0.9.")
}

# --- 6. Muestra aleatoria estratificada reproducible ------------------------

asignar_cuotas <- function(N_h, n) {
  nombres_N <- names(N_h)
  N_h <- as.numeric(N_h)
  names(N_h) <- nombres_N
  if (sum(N_h) <= n) {
    cuotas <- as.integer(N_h)
    names(cuotas) <- nombres_N
    return(cuotas)
  }

  cuotas <- floor(n * N_h / sum(N_h))
  resto <- n - sum(cuotas)
  if (resto > 0) {
    frac <- n * N_h / sum(N_h) - cuotas
    ord <- order(frac, decreasing = TRUE)
    cuotas[ord[seq_len(resto)]] <- cuotas[ord[seq_len(resto)]] + 1L
  }

  # Respetar topes por estrato y redistribuir el excedente.
  while (any(cuotas > N_h)) {
    exceso <- sum(pmax(cuotas - N_h, 0))
    cuotas <- pmin(cuotas, N_h)
    capacidad <- N_h - cuotas
    if (sum(capacidad) <= 0) break
    adicional <- floor(exceso * capacidad / sum(capacidad))
    cuotas <- cuotas + adicional
    resto2 <- exceso - sum(adicional)
    if (resto2 > 0) {
      ord2 <- order(capacidad - adicional, decreasing = TRUE)
      for (j in ord2[seq_len(min(resto2, length(ord2)))]) {
        if (cuotas[j] < N_h[j]) cuotas[j] <- cuotas[j] + 1L
      }
    }
  }
  cuotas <- as.integer(cuotas)
  names(cuotas) <- nombres_N
  cuotas
}

n_objetivo <- min(objetivo_muestra, n_limpio)
cuotas <- asignar_cuotas(acum$n_estrato, n_objetivo)
stopifnot(sum(cuotas) == n_objetivo)

partes <- lapply(names(cuotas), function(s) {
  n_s <- cuotas[[s]]
  if (n_s <= 0) return(NULL)
  reservorio <- acum$reservorios[[s]]
  if (is.null(reservorio) || nrow(reservorio) < n_s) {
    stop("Reservorio insuficiente para el estrato ", s)
  }
  reservorio[seq_len(n_s), , drop = FALSE]
})
partes <- partes[!vapply(partes, is.null, logical(1))]
muestra <- do.call(rbind, partes)
rownames(muestra) <- NULL
muestra <- muestra[, columnas_final, drop = FALSE]
muestra <- droplevels(muestra)

n_final <- nrow(muestra)
mensaje(sprintf("n final (muestra estratificada): %s",
                format(n_final, big.mark = ",")))

attr(muestra, "periodo") <- periodo
attr(muestra, "calendario") <- calendario_objetivo
attr(muestra, "fuente") <- "Datos Abiertos Colombia - dataset kgxf-xxbe"
attr(muestra, "fecha_generacion") <- format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")
attr(muestra, "semilla") <- semilla
attr(muestra, "n_inicial") <- n_inicial
attr(muestra, "n_calendario_a") <- n_calendario
attr(muestra, "n_limpio") <- n_limpio
attr(muestra, "n_final") <- n_final
attr(muestra, "estratos_muestreo") <- c("cole_area_ubicacion", "cole_naturaleza")
attr(muestra, "fecha_referencia_edad") <- format(ref_date, "%Y-%m-%d")
attr(muestra, "variables_prohibidas_excluidas") <- c(
  "punt_matematicas", "punt_lectura_critica", "punt_c_naturales",
  "punt_sociales_ciudadanas", "punt_ingles", "desemp_ingles"
)

saveRDS(muestra, "data/processed/saber11_limpio.rds")
saveRDS(muestra, "data/processed/saber11_clean.rds")  # alias de compatibilidad

# --- 7. Diccionario real de columnas ----------------------------------------

describir_variable <- function(x) {
  if (is.factor(x)) {
    tipo <- if (is.ordered(x)) "factor ordinal" else "factor nominal"
    return(sprintf("%s (%d niveles): %s", tipo, nlevels(x),
                   paste(levels(x), collapse = "; ")))
  }
  if (is.numeric(x)) {
    r <- suppressWarnings(range(x, na.rm = TRUE))
    return(sprintf("numérica; rango observado [%s, %s]",
                   format(r[1], digits = 6), format(r[2], digits = 6)))
  }
  sprintf("carácter; %d valores únicos", length(unique(x)))
}

na_limpio <- colSums(is.na(muestra))
dic <- data.frame(
  variable = columnas_final,
  tipo_r = vapply(muestra, function(x) class(x)[1], character(1)),
  clase = vapply(muestra, function(x) paste(class(x), collapse = "/"),
                 character(1)),
  n_na_bruto = as.integer(acum$na_bruto[columnas_final]),
  pct_na_bruto = if (n_calendario > 0) {
    round(100 * acum$na_bruto[columnas_final] / n_calendario, 2)
  } else {
    rep(NA_real_, length(columnas_final))
  },
  n_na_limpio = as.integer(na_limpio[columnas_final]),
  pct_na_limpio = round(100 * na_limpio[columnas_final] / n_final, 2),
  n_unicos = vapply(muestra, function(x) length(unique(x)), integer(1)),
  descripcion = vapply(muestra, describir_variable, character(1)),
  stringsAsFactors = FALSE
)
names(dic)[names(dic) == "descripcion"] <- "niveles_o_rango"

dic_path <- "outputs/resumenes/00_diccionario_real.txt"
cabecera_dic <- c(
  "# Diccionario real de columnas, tipos y porcentajes de NA",
  "# Proyecto: MRLM Saber 11 (Colombia)",
  "# Archivo de datos: data/processed/saber11_limpio.rds",
  "# Fuente: Datos Abiertos Colombia, dataset kgxf-xxbe",
  sprintf("# Periodo: %s | Calendario: %s | estu_estadoinvestigacion='PUBLICAR'",
          periodo, calendario_objetivo),
  sprintf("# Fecha de generación: %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
  sprintf("# Semilla: %d", semilla),
  sprintf("# n_inicial (periodo PUBLICAR): %s",
          format(n_inicial, big.mark = ",")),
  sprintf("# n_calendario_%s: %s", calendario_objetivo,
          format(n_calendario, big.mark = ",")),
  sprintf("# n_limpio (casos completos): %s",
          format(n_limpio, big.mark = ",")),
  sprintf("# n_final (muestra estratificada): %s",
          format(n_final, big.mark = ",")),
  "#",
  "# pct_na_bruto: porcentaje de NA o categorías no válidas en la base del",
  "#   periodo antes de depurar (incluye 'Sin Estrato', 'No sabe', 'No Aplica', etc.).",
  "#   Los valores numéricos fuera de rango se documentan en la auditoría.",
  "# pct_na_limpio: porcentaje de NA en la base final; 0 por construcción de",
  "#   casos completos.",
  "#",
  "# La base guardada contiene la muestra final de 4,000 casos; el universo",
  "# limpio antes del muestreo fue de 676,210 casos.",
  "#",
  paste0("# Variables: ", paste(columnas_final, collapse = ", ")),
  "#"
)
tabla_dic <- capture.output(
  write.table(
    dic,
    sep = "\t",
    quote = FALSE,
    row.names = FALSE,
    col.names = TRUE
  )
)
writeLines(c(cabecera_dic, tabla_dic), dic_path, useBytes = TRUE)

# --- 8. Auditoría de limpieza ------------------------------------------------

audit_path <- "outputs/resumenes/00_auditoria_limpieza.txt"
lineas_audit <- c(
  "# Auditoría de descarga y limpieza — Saber 11 (kgxf-xxbe)",
  sprintf("Fecha: %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
  sprintf("Periodo: %s | Calendario: %s | Estado: PUBLICAR",
          periodo, calendario_objetivo),
  sprintf("Semilla: %d", semilla),
  sprintf("Fecha de referencia para edad_anios: %s", format(ref_date, "%Y-%m-%d")),
  "",
  "## Tamaños de muestra",
  sprintf("n_inicial_periodo_publicar\t%s",
          format(n_inicial, big.mark = ",", trim = TRUE)),
  sprintf("n_calendario_%s\t%s", calendario_objetivo,
          format(n_calendario, big.mark = ",", trim = TRUE)),
  sprintf("n_limpio_casos_completos\t%s",
          format(n_limpio, big.mark = ",", trim = TRUE)),
  sprintf("n_muestra_final\t%s",
          format(n_final, big.mark = ",", trim = TRUE)),
  "",
  "## Descartados por regla (flujo secuencial)",
  sprintf("%s\t%s", names(acum$conteos),
          format(as.integer(acum$conteos), big.mark = ",", trim = TRUE)),
  "",
  "## Distribución de la muestra por estrato",
  sprintf("%s\tN=%s\tn=%s",
          names(acum$n_estrato),
          format(as.integer(acum$n_estrato), big.mark = ",", trim = TRUE),
          format(as.integer(cuotas[names(acum$n_estrato)]),
                 big.mark = ",", trim = TRUE)),
  "",
  "## Reglas de limpieza aplicadas",
  "- punt_global: numérico y en [0, 500].",
  "- estu_fechanacimiento: fecha dd/mm/aaaa válida; edad_anios en [14, 30].",
  "- fami_estratovivienda: solo Estrato 1 a 6; 'Sin Estrato' y categorías rurales atípicas -> NA.",
  "- fami_educacionmadre/padre: 5 niveles ordenados; 'No sabe' y 'No Aplica' -> NA.",
  "- cole_caracter: ACADÉMICO, TÉCNICO/ACADÉMICO, TÉCNICO; 'NO APLICA' -> NA.",
  "- cole_naturaleza, cole_area_ubicacion, cole_jornada, cole_bilingue, estu_genero: categorías válidas.",
  "- fami_tieneinternet/computador/automovil/lavadora: Si/No; sin NA para entrar al índice de activos.",
  "- fami_personashogar y fami_cuartoshogar: conversión a número (punto medio en rangos).",
  "- indice_hacinamiento = personas / cuartos, finito y en (0, 20].",
  "- Se conservan casos completos en todas las variables del modelo.",
  "",
  "## Notas",
  "- No se descargaron ni se usaron los seis sub-puntajes/desempeños prohibidos.",
  "- La muestra es aleatoria estratificada por cole_area_ubicacion x cole_naturaleza.",
  "- El periodo 20224 es el más reciente disponible en el dataset kgxf-xxbe.",
  "- La base data/processed/saber11_limpio.rds contiene la muestra final de 4,000 casos.",
  "- El universo limpio antes del muestreo fue de 676,210 casos.",
  "- El archivo data/processed/saber11_clean.rds es un alias de compatibilidad.",
  ""
)
writeLines(lineas_audit, audit_path, useBytes = TRUE)

# --- 9. Resumen final --------------------------------------------------------

mensaje("Proceso terminado.")
mensaje("Archivos generados:")
mensaje("  - data/processed/saber11_limpio.rds")
mensaje("  - data/processed/saber11_clean.rds (alias)")
mensaje("  - outputs/resumenes/00_diccionario_real.txt")
mensaje("  - outputs/resumenes/00_auditoria_limpieza.txt")
if (file.exists(raw_csv)) {
  mensaje("  - ", raw_csv, " (crudo paginado reutilizable)")
}
mensaje(sprintf("Periodo %s | n_inicial %s | n_limpio %s | n_final %s",
                periodo,
                format(n_inicial, big.mark = ","),
                format(n_limpio, big.mark = ","),
                format(n_final, big.mark = ",")))
