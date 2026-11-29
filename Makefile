.PHONY: r_all pdf pdf_corto clean verify all

r_all:
	Rscript R/00_descarga_y_limpieza.R
	Rscript R/01_analisis_descriptivo.R
	Rscript R/02_ajuste_modelo.R
	Rscript R/03_validacion_modelo.R
	Rscript R/04_uso_modelo.R

pdf:
	cd informe && latexmk -pdf -interaction=nonstopmode -file-line-error main.tex

pdf_corto:
	cd informe && latexmk -pdf -interaction=nonstopmode -file-line-error informe_corto.tex

verify:
	@echo "Verificando existencia de resumenes por capitulo..."
	@test -f outputs/resumenes/cap01_resultados.txt
	@test -f outputs/resumenes/cap02_resultados.txt
	@test -f outputs/resumenes/cap03_resultados.txt
	@test -f outputs/resumenes/cap04_resultados.txt
	@echo "Verificando warnings criticos en main.log..."
	@if [ -f informe/main.log ]; then \
		! grep -E "LaTeX Warning: Reference .* undefined|Emergency stop" informe/main.log; \
	else \
		echo "  (informe/main.log no existe; ejecuta 'make pdf' primero)"; \
	fi
	@echo "Verificacion completada con exito."

clean:
	cd informe && latexmk -C || true

all: r_all pdf verify
