# buscador-template — esqueleto reutilizable

Plantilla base para construir buscadores agénticos modulares en Claude Code, siguiendo el patrón ya validado en `buscador_coches`. **No se ejecuta directamente.** Se clona a una carpeta nueva y se personaliza.

## Filosofía heredada

> **Cada dato del informe debe coincidir exactamente con la fuente origen, y cada enlace debe llevar exactamente al recurso que la tarjeta promete. Si no se puede verificar, no se afirma.**

Regla absoluta. Por encima de cualquier otra consideración.

## Estructura

```
buscador-template/
├── .claude/
│   ├── commands/        # 6 slash commands base con prefijo bt-
│   ├── agents/          # subagente plantilla bt-lote-investigador
│   └── skills/          # 8 skills aisladas con prefijo bt-
├── data/
│   ├── config.json
│   ├── criterios.json
│   ├── historial_analizados.json
│   ├── seleccionados.json
│   ├── feedback.json
│   ├── ejecuciones.json
│   ├── propuestas_mejora.json
│   └── lotes/
├── dashboards/
│   ├── dashboard.html
│   └── control.html
├── scripts/
├── docs/
├── README.md
├── bootstrap.ps1   # script para clonar y renombrar prefijo
└── serve.py
```

## Skills (8 base)

| Skill | Función |
|---|---|
| `bt-orquestador` | Coordina ejecución, despacha N subagentes, consolida, dispara dashboard y auto-mejora |
| `bt-recolector` | Calcula slices disjuntos para repartir entre subagentes |
| `bt-evaluador` | Aplica rúbrica de `criterios.json` a cada item |
| `bt-historial` | Hashing, dedup entre lotes y ejecuciones, persistencia |
| `bt-criterios` | Gestiona `criterios.json` con trazabilidad (cada cambio confirmado) |
| `bt-feedback` | Captura feedback humano y lo traduce en propuestas |
| `bt-dashboard` | Genera el HTML final autocontenido |
| `bt-automejora` | Propone mejoras al sistema con explicación y confirmación |

## Slash commands (6 base)

`/bt-buscar`, `/bt-status`, `/bt-feedback`, `/bt-criterios`, `/bt-dashboard`, `/bt-reset`

## Subagente plantilla

`bt-lote-investigador` — recibe slice + criterios + hashes a evitar, devuelve hasta N candidatos verificados.

## Cómo personalizar para un dominio nuevo

### Opción A — script bootstrap

```powershell
pwsh bootstrap.ps1 -Target "..\buscador-X" -Prefix "x"
```

Copia toda la plantilla, renombra `bt-` → `x-` en archivos y referencias internas, y deja la carpeta lista para que ajustes:

1. `data/config.json` con parámetros de tu dominio
2. `data/criterios.json` con rúbrica inicial razonable de tu dominio
3. Skill investigadora — adaptar `bt-lote-investigador` a la fuente de datos real
4. `bt-evaluador` — verificar que los factores de la rúbrica se aplican correctamente
5. `bt-dashboard` — adaptar columnas y filtros al dominio

### Opción B — copia manual

```powershell
Copy-Item -Recurse "buscador-template" "..\buscador-X"
# luego renombra prefijos a mano y ajusta como en opción A
```

## Flujo end-to-end (común a todos los buscadores derivados)

1. Usuario invoca `/X-buscar`
2. Orquestador lee `config.json`, presenta resumen, pide confirmación
3. Recolector calcula N "slices" disjuntos
4. Se lanzan N subagentes en paralelo con: slice + criterios + hashes a evitar
5. Cada subagente devuelve su `lote_NNN.json` con candidatos puntuados
6. Orquestador hace merge, dedup y re-rankea globalmente → `seleccionados.json`
7. Dashboard generado en `dashboards/dashboard.html`
8. Auto-mejora analiza la ejecución y propone cambios → confirmación humana

## Auto-mejora recursiva

Cada proyecto derivado tendrá su `*-automejora` que tras cada ejecución analiza patrones (qué falló, qué dudas surgieron, qué se podría hacer mejor) y propone cambios concretos a criterios, slices, prompts del subagente o config — siempre con explicación y confirmación. Las propuestas se loguean en `data/propuestas_mejora.json` aunque las rechaces.
