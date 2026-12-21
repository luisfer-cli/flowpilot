# Propuesta de separación funcional de FlowPilot

## Objetivo

Separar el producto por dominios de usuario, no por el origen histórico de los
archivos. Cada dominio debe tener una responsabilidad clara, una entrada
principal y sus subfunciones relacionadas.

## Navegación principal propuesta

```text
Inicio
Planificar
  ├─ Tareas
  ├─ Bandeja de entrada
  ├─ Agenda
  ├─ Horarios
  └─ Revisión
Foco
  ├─ Temporizador
  └─ Tiempo registrado
Objetivos
  ├─ Metas
  ├─ Proyectos
  ├─ Hábitos
  └─ Rutinas
Bienestar
  ├─ Energía
  ├─ Descansos
  └─ Diario
Analizar
  ├─ Reportes
  ├─ Consistencia
  └─ Relaciones
Ajustes
  ├─ Apariencia e idioma
  ├─ Notificaciones
  ├─ IA
  ├─ Categorías y referencias
  ├─ Automatizaciones
  └─ Backup y exportación
```

En móvil, estas entradas pueden reducirse a Inicio, Planificar, Foco,
Objetivos y Más. En escritorio pueden mostrarse todas en el rail.

## Mapa de dominios

### 1. `features/home`

Responsabilidad: resumen ejecutivo del día.

- Dashboard.
- Progreso diario.
- Acciones rápidas.
- Recomendación de siguiente tarea.
- Widget de hoy.
- Tour de primera ejecución.

No debe contener lógica de edición de tareas, reportes ni configuración.

### 2. `features/planning`

Responsabilidad: decidir qué hacer y cuándo hacerlo.

- Tareas.
- Editor de tareas.
- Bandeja de entrada.
- Captura rápida.
- Agenda/calendario.
- Bloques de tiempo.
- Horarios semanales.
- Revisión diaria/semanal.
- Recurrencia.
- Smart planner.

La agenda y los horarios deben compartir componentes de tiempo, pero no
mezclarse con la persistencia de tareas.

### 3. `features/focus`

Responsabilidad: ejecutar trabajo y medir el tiempo.

- Pomodoro.
- Flowmodoro.
- Deep Work.
- Temporizador libre.
- Pantalla completa de foco.
- Sesiones de foco.
- Tracking manual y automático.
- Metas de tiempo por categoría.

Renombrar el concepto público de `Pomodoro` a `Foco` porque Pomodoro es solo uno
de los cuatro modos.

### 4. `features/goals`

Responsabilidad: progreso sostenido y resultados.

- Metas de tiempo.
- Áreas.
- Proyectos.
- Hitos.
- Hábitos.
- Rutinas.
- Rachas y cumplimiento.

Hábitos y rutinas pueden tener pantallas independientes, pero deben pertenecer al
mismo contexto de objetivos, no a un módulo genérico de energía.

### 5. `features/wellbeing`

Responsabilidad: gestionar energía personal y recuperación.

- Energía.
- Estado de ánimo.
- Descansos.
- Capacidad.
- Perfil de productividad.
- Balance por áreas.
- Diario personal.
- Problemas/bloqueos.

La matriz de Eisenhower no debe vivir aquí: pertenece a planificación.

### 6. `features/insights`

Responsabilidad: entender el comportamiento y los resultados.

- Reportes.
- Gráficas.
- Consistencia.
- Comparación planificado/registrado.
- Relaciones entre elementos.
- Exportación de reportes.

### 7. `features/settings`

Responsabilidad: configuración transversal y mantenimiento local.

- Apariencia.
- Idioma y formatos.
- Notificaciones.
- Categorías, contextos y estados.
- Automatizaciones.
- IA/OpenRouter.
- Backup y restauración.
- Exportaciones generales.

## Capas técnicas recomendadas dentro de cada dominio

Cada dominio debe evolucionar hacia esta forma:

```text
features/<domain>/
  presentation/
    screens/
    widgets/
    controllers/
  application/
    use_cases/
  domain/
    models/
    policies/
  data/
    repositories/
    mappers/
```

No es necesario hacer una migración masiva de una sola vez. La estructura
actual puede mantenerse temporalmente, pero las nuevas funcionalidades deben
seguir estos límites.

## Reubicación concreta de archivos actuales

| Ubicación actual | Destino conceptual |
|---|---|
| `features/dashboard` | `features/home` |
| `features/tasks` | `features/planning/tasks` |
| `features/inbox` | `features/planning/inbox` |
| `features/review` | `features/planning/review` |
| `features/calendar` | `features/planning/calendar` |
| `features/schedules` | `features/planning/schedules` |
| `features/recurrence` | `features/planning/recurrence` |
| `features/pomodoro` | `features/focus/timer` |
| `features/tracking` | `features/focus/tracking` |
| `features/goals` | `features/goals/goals` |
| `features/habits` | `features/goals/habits` y `features/goals/routines` |
| `features/energy` | Separar entre `planning`, `wellbeing`, `insights` y `settings` |
| `features/stats` | `features/insights/reports` |
| `features/ai` | `features/settings/ai` + integración en `planning/inbox` |
| `features/reminders` | `features/settings/notifications` |
| `features/categories` | `features/settings/references` |

## Orden de implementación recomendado

### Fase 1 — Navegación coherente

- Añadir un `PlanningModuleScreen`.
- Añadir un `GoalsModuleScreen`.
- Añadir un `WellbeingModuleScreen`.
- Añadir un `InsightsModuleScreen`.
- Conectar las pantallas huérfanas con rutas explícitas.
- Mantener compatibilidad con las rutas existentes.

### Fase 2 — Separación de código

- Mover pantallas por dominio.
- Extraer componentes compartidos de calendario y tiempo.
- Separar los repositorios que hoy agrupan dominios distintos.
- Crear providers por dominio, evitando que `app/providers.dart` sea un
  contenedor global de todo.

### Fase 3 — Completar huecos funcionales

- Crear UI de proyectos y hitos.
- Hacer accesible el asistente IA.
- Hacer accesible revisión, inbox, hábitos, bienestar y automatizaciones.
- Definir acciones reales de las reglas de automatización.
- Unificar recordatorios y notificaciones.

### Fase 4 — Limpieza

- Eliminar compositores duplicados (`FocusScreen` frente a
  `PomodoroModuleScreen`).
- Eliminar nombres históricos como `features/energy` cuando ya no representen
  el contenido.
- Actualizar README, rutas, pruebas y documentación.
- Añadir pruebas de navegación para cada módulo.

## Reglas para evitar que vuelva a desordenarse

1. Toda pantalla funcional debe tener una ruta o ser explícitamente un
   componente interno.
2. Un dominio no debe importar pantallas de otro dominio; debe comunicarse por
   casos de uso, providers o contratos.
3. `app/` solo coordina composición, routing, tema y providers raíz.
4. `data/` solo contiene persistencia y repositorios, no decisiones de UI.
5. Los nombres públicos deben representar el objetivo del usuario:
   `Foco`, `Planificar`, `Objetivos`, `Bienestar`, `Analizar`.
6. Las funciones transversales como backup, notificaciones e IA deben tener un
   dueño claro en Ajustes y adaptadores reutilizables.
7. Cada módulo debe tener estados de carga, vacío, error y éxito probados.

## Decisión pendiente

La reorganización física de carpetas ya fue aplicada para los dominios activos.
La siguiente decisión pendiente es si se desea conectar `review_screen.dart` y
crear una experiencia completa de proyectos, que actualmente se conservan como
capacidades internas sin una entrada principal.

