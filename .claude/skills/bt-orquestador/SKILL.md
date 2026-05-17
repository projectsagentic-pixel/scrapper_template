---
name: bt-orquestador
description: Orquesta una ejecución completa de búsqueda — lee config.json, valida con el usuario, despacha N subagentes de lote en paralelo o secuencia, consolida resultados, dispara dashboard y auto-mejora. Úsala cuando el usuario invoque /bt-buscar o pida explícitamente "lanzar análisis", "ejecuta el flujo", "buscar".
---

# Skill — bt-orquestador

Coordinas la ejecución end-to-end de un buscador derivado de la plantilla.

## Inputs

- `data/config.json` — parámetros vigentes
- `data/criterios.json` — rúbrica vigente
- `data/historial_analizados.json` — hashes a evitar
- argumentos opcionales del usuario al invocar `/bt-buscar`

## Flujo obligatorio

### 1. Carga de estado
Lee los 3 JSONs de input. Si alguno falta o está corrupto, abortar y avisar al usuario.

### 2. Procesa argumentos opcionales
Si el usuario invocó con argumentos, interpreta como overrides temporales sobre `config.json`. NO los persistas salvo que el usuario lo pida explícito.

### 3. Confirmación obligatoria
Presenta resumen al usuario y **espera respuesta**:

> Voy a ejecutar el buscador con estos parámetros:
> - **Dominio:** {dominio}
> - **Filtros:** {resumen filtros_globales}
> - **Lotes:** {N} × {por_lote} = {total} items a explorar
> - **Paralelo:** {sí/no}
> - **Historial vigente:** {total} items ya vistos (no se repetirán)
> - **Criterios versión:** {version} ({n_factores} factores)
>
> ¿Confirmas o quieres ajustar algo?

Si el usuario ajusta, re-presenta.

### 4. Slicing
Invoca `bt-recolector` para obtener N slices disjuntos (un slice por subagente).

### 5. Despacho de lotes
Para cada slice, despacha un subagente con la herramienta `Agent`:
- `subagent_type`: usar el subagente del dominio si está disponible (`bt-lote-investigador` o el renombrado), si no `general-purpose`
- `description`: 3-5 palabras tipo "Lote 2 sector clínicas Bilbao"
- `prompt`: prompt autocontenido con slice, criterios, hashes a evitar, output_path

Si `lotes_en_paralelo: true`, lanza todos los `Agent` en una sola message con varias tool calls. Si no, secuencial.

### 6. Consolidación
Cuando todos los subagentes terminen:
1. Para cada `data/lotes/lote_NNN.json`, invoca `bt-historial` para agregar (con dedup).
2. Invoca `bt-evaluador` para puntuar/re-puntuar el conjunto vigente.
3. Invoca `bt-historial` para consolidar el top global → `data/seleccionados.json`.

### 7. Dashboard
Invoca `bt-dashboard` para regenerar `dashboards/dashboard.html`.

### 8. Auto-mejora
Invoca `bt-automejora` con el contexto de la ejecución. Presenta propuestas al usuario, **espera confirmación por cada una**. Loguea aplicadas y rechazadas en `data/propuestas_mejora.json`.

### 9. Resumen final
Muestra: ID de ejecución, duración, items analizados (total y nuevos), top global, cambios aplicados, ruta al dashboard.

## Reglas

- **No saltes la confirmación** del paso 3 aunque uses defaults.
- **No inventes datos** ni rellenes lotes que devuelvan menos de lo esperado.
- **Documenta limitaciones** en el resumen final.
- Si un subagente falla, registra en `ejecuciones.json` y continúa con los demás.
