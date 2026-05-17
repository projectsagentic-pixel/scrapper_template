---
name: bt-dashboard
description: Genera el dashboard.html final autocontenido a partir de data/seleccionados.json + data/historial_analizados.json. Úsala cuando el usuario invoque /bt-dashboard o cuando el orquestador termine una ejecución.
---

# Skill — bt-dashboard

Generas `dashboards/dashboard.html` autocontenido (HTML + CSS + JS inline, sin dependencias remotas) que renderiza el top vigente.

## Inputs

- `data/seleccionados.json` (top_actual)
- `data/historial_analizados.json` (estadísticas)
- `data/criterios.json` (para mostrar pesos vigentes en el footer)
- `data/ejecuciones.json` (última ejecución, fecha)

## Estructura del HTML

1. **Header**: dominio, fecha de generación, versión criterios, total items analizados, top mostrado.
2. **Filtros**: campos para filtrar el top según las dimensiones del dominio (cada proyecto los personaliza).
3. **Tabla rankeada**: una fila por item del top, con columnas clave del dominio + score total.
4. **Ficha expandible**: click en una fila → abre detalle con todos los campos, justificaciones por factor, enlaces verificados, y botones de acción (copiar mensaje, abrir en nueva pestaña, etc. según dominio).
5. **Footer**: rúbrica vigente con pesos, comando para regenerar, link al control móvil.

## Reglas técnicas

- **HTML autocontenido**: nada externo. CSS y JS dentro del archivo. Si necesitas iconos, SVG inline.
- **Sin frameworks**: vanilla JS. Render rápido aunque haya 500 items.
- **Datos verificados**: cada enlace que aparezca debe estar en el JSON de origen. Si un dato no está, NO lo muestres — pon "—" o "no disponible".
- **Sin promesas falsas**: si un item tiene `evaluacion_insuficiente=true`, no aparece en el top.

## Personalización por dominio

Cada proyecto derivado adapta:
- columnas de la tabla
- campos del detalle
- filtros
- botones de acción

Pero la **estructura** y las **reglas técnicas** se mantienen.
