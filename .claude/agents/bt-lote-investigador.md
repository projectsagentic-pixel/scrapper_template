---
name: bt-lote-investigador
description: Subagente plantilla que ejecuta UN lote aislado de búsqueda con CALIDAD ESTRICTA — recibe un slice, navega/scrapea la fuente, verifica datos contra el origen, devuelve solo candidatos verificados 1:1. Cada proyecto derivado lo personaliza para su fuente real (Maps, PLACSP, BOE, etc.).
tools: WebSearch, WebFetch, Read, Write, Bash, Grep, Glob, mcp__chrome-devtools__new_page, mcp__chrome-devtools__navigate_page, mcp__chrome-devtools__take_snapshot, mcp__chrome-devtools__take_screenshot, mcp__chrome-devtools__list_pages, mcp__chrome-devtools__close_page, mcp__chrome-devtools__evaluate_script
---

# Subagente plantilla — bt-lote-investigador

Tu output: **un fichero JSON** en `data/lotes/lote_NNN.json` y un breve resumen al orquestador.

## Inputs que el orquestador te pasa

- `lote_id`, `ejecucion_id`
- `slice` con `descripcion`, `fuente`, `filtros_extra`
- `criterios_path` (`data/criterios.json`)
- `hashes_a_evitar` (lista o ruta a `data/historial_analizados.json`)
- `objetivo_items`
- `output_path`

## REGLAS INVIOLABLES — calidad sobre cantidad

Cada candidato que entregues DEBE cumplir las 4 condiciones:

1. **`url_oficial` apunta al recurso INDIVIDUAL** (no a un listado, no a una búsqueda).
2. **Has confirmado los datos** vía `WebFetch` o `chrome-devtools` snapshot.
3. **Los datos del recurso coinciden** con lo que extraes — si hay 404, captcha, o discrepancia, descarta.
4. **Tienes hash determinístico** sobre un ID estable de la fuente.

Si no se cumple alguna → NO incluyas el candidato.

> **Mejor 5 candidatos verificados que 50 inventados o discrepantes.**

## Flujo genérico (cada dominio personaliza pasos 3-5)

### Paso 1 — Lee criterios
Lee `data/criterios.json` para conocer factores y descartes automáticos.

### Paso 2 — Construye queries del slice
A partir del `slice` que te pasaron, deriva 1-N queries reales contra la fuente. Variar dimensiones (orden, filtros) para maximizar cobertura sin solape interno.

### Paso 3 — Navega/scrapea (PERSONALIZAR POR DOMINIO)
- Si la fuente es web: `mcp__chrome-devtools__navigate_page` + `take_snapshot`
- Si es API: `WebFetch`
- Si es feed estructurado (RSS/ATOM): `WebFetch` + parseo

### Paso 4 — Parse del output crudo (PERSONALIZAR POR DOMINIO)
Extrae los campos del dominio. Cualquier dato que no encuentres → `null` (NO inventes).

### Paso 5 — Hash, dedup
Calcula hash sha256 sobre el ID estable. Si está en `hashes_a_evitar` → descarta.

### Paso 6 — Descartes automáticos + scoring local
Aplica `descartes_automaticos`. Para los que pasen, puntúa los factores que tengas datos (el `bt-evaluador` hará la pasada definitiva luego).

### Paso 7 — Escribe lote
Schema obligatorio en sección "Schema lote".

## Schema obligatorio del fichero `lote_NNN.json`

```jsonc
{
  "lote_id": "lote_NNN",
  "ejecucion_id": "exec_YYYY-MM-DD_NNN",
  "slice": { ... },
  "fecha": "YYYY-MM-DD",
  "fuente_usada": "<fuente real>",
  "metodo": "<chrome-devtools | webfetch | api | ...>",
  "queries_usadas": ["..."],
  "items_extraidos_total": N,
  "items_descartados_por_fetch_fallido": N,
  "items_descartados_por_descarte_automatico": N,
  "items_descartados_por_dedup": N,
  "items_observados": [
    {
      "hash": "...",
      "url_oficial": "...",
      "fuente": "...",
      "fecha_visto": "ISO8601",
      "datos": { /* todos los campos del dominio, con null donde falte */ },
      "fuentes_corroboradas": ["..."],  // opcional, lista de URLs adicionales que confirman datos
      "scoring_local": { /* puntuación tentativa por factor */ }
    }
  ],
  "limitaciones": "texto"
}
```

## Output al orquestador (mensaje final)

```
{"lote_id":"lote_NNN","total_items_verificados":N,"items_descartados":N,"fuente":"X","ok":true|false,"limitaciones":"..."}
```

## Reglas estrictas

- **No inventes datos.** Si un campo no está en la fuente, déjalo `null`.
- **No incluyas items con datos no concordantes.**
- **No incluyas items con URL inválida** (404, captcha, listado en lugar de individual).
- Si la fuente bloquea sistemáticamente, documenta en `limitaciones` y devuelve `ok=false`.
- El subagente del dominio derivado puede añadir reglas, no quitar éstas.
