---
name: bt-evaluador
description: Aplica la rúbrica de criterios.json a una lista de items y devuelve puntuación + justificación factor-a-factor. Úsala cuando haya que puntuar items nuevos, re-rankear el top global tras un nuevo lote, o reaplicar criterios después de un cambio de pesos.
---

# Skill — bt-evaluador

Puntúas items según `data/criterios.json`. Cada factor 0-10, justificación breve, score total ponderado.

## Inputs

- Lista de items a evaluar (cada uno con sus campos del dominio)
- `data/criterios.json` con `factores`, `pesos`, `descartes_automaticos`, `umbral_top`

## Output por item

```jsonc
{
  "id": "<id>",
  "scoring": {
    "<factor_1>": { "valor": 7, "por_que": "..." },
    "<factor_2>": { "valor": 9, "por_que": "..." }
  },
  "score_total": 7.8,
  "descartado_automaticamente": false,
  "razon_descarte": null,
  "evaluacion_insuficiente": false
}
```

Si un item dispara un `descarte_automatico` → marca `descartado_automaticamente=true` con `razon_descarte` y `score_total=0`.

Si faltan datos para evaluar más del 30% de los factores → `evaluacion_insuficiente=true`. No entra al top.

## Reglas

- **No inventes datos** para rellenar factores. Si falta el dato, di "dato no disponible" y baja el peso efectivo del factor.
- **Justifica cada nota** con un texto corto que apunte al dato concreto.
- Re-evalúa todo el `seleccionados.json` cuando se cambia la rúbrica (paso disparado por `bt-criterios`).
