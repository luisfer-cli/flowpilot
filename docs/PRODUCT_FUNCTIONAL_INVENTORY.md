# Inventario funcional de FlowPilot

Este inventario está basado en el código actual del repositorio. Distingue entre
funcionalidades visibles desde la navegación principal y funcionalidades
implementadas pero no expuestas por una ruta.

## 1. Resumen del producto

FlowPilot es una aplicación local-first de productividad personal:

- Aplicación Flutter multiplataforma.
- Persistencia local en SQLite mediante Drift.
- Sin cuenta obligatoria, backend ni sincronización en la nube.
- Inglés y español.
- Tema claro, oscuro o del sistema.
- Datos exportables y restaurables.
- IA opcional mediante OpenRouter.

## 2. Funcionalidades visibles actualmente

### 2.1 Inicio / Dashboard

- Saludo y fecha actual.
- Progreso de tareas del día.
- Conteo de tareas abiertas.
- Lista resumida de tareas pendientes de hoy.
- Acciones rápidas para:
  - crear una tarea;
  - iniciar foco;
  - abrir agenda;
  - captura rápida.
- Recomendación de la siguiente tarea.
- Planificación automática de tareas recomendadas en bloques de agenda.
- Actualización manual de datos.
- Widget de escritorio con el resumen de hoy.
- Widget Android con progreso y títulos de tareas.
- Tour de primera ejecución.

### 2.2 Tareas

- Vistas:
  - Hoy;
  - Entrada;
  - Próximas;
  - Todas.
- Búsqueda de tareas.
- Filtro por prioridad alta.
- Filtro por categoría.
- Agrupación por estado.
- Estados configurables iniciales:
  - Pendiente;
  - En curso;
  - Completada.
- Crear y editar tareas.
- Completar y deshacer completado.
- Prioridad.
- Categoría.
- Fecha de vencimiento.
- Reprogramar.
- Posponer para mañana.
- Duplicar tarea.
- Convertir tarea en evento.
- Archivar y eliminar.
- Tareas recurrentes.
- Subtareas.
- Checklist.
- Notas.
- Estimación y tiempo real.
- Requerimiento de energía y concentración.
- Contexto.
- Proyecto y meta asociados en el modelo de datos.
- Etiquetas en el modelo de datos.
- Captura rápida de texto.

### 2.3 Agenda / Calendario

- Vista diaria.
- Vista semanal.
- Vista mensual.
- Navegación anterior, siguiente y volver a hoy.
- Eventos de calendario.
- Eventos de todo el día.
- Ubicación, notas y color del evento.
- Bloques de tiempo.
- Bloques flexibles, fijos, buffer y transición.
- Vinculación de bloques con tareas.
- Bloques bloqueados.
- Arrastrar/mover bloques.
- Rutinas y tareas mostradas dentro de la agenda.
- Horarios semanales aplicables a una semana.
- Recordatorios asociados a elementos.

### 2.4 Foco y tiempo

- Modos:
  - Libre;
  - Pomodoro;
  - Deep Work;
  - Flowmodoro.
- Configuración de foco.
- Sesiones de concentración.
- Fases de foco y descanso.
- Pausar, reanudar, finalizar y abandonar.
- Conteo de interrupciones.
- Selección de tarea y categoría.
- Pantalla de foco a pantalla completa.
- Mantener la pantalla activa durante una sesión.
- Historial de sesiones.
- Estadísticas del día.
- Registro de tiempo manual.
- Temporizador de tiempo en curso.
- Detener o descartar un registro.
- Editar y eliminar entradas de tiempo.
- Metas diarias de tiempo por categoría.

### 2.5 Rutinas y horarios

- Crear, editar y eliminar rutinas.
- Activar y desactivar rutinas.
- Pasos ordenados dentro de una rutina.
- Duración estimada por paso.
- Hora de inicio y fin.
- Días de la semana.
- Categoría.
- Marcar rutina como completada.
- Historial y racha de completado.
- Plantillas de horario semanal.
- Bloques dentro de plantillas.
- Aplicar una plantilla a una semana.

### 2.6 Metas

- Crear metas de tiempo por categoría.
- Periodos:
  - diario;
  - semanal;
  - mensual;
  - trimestral;
  - anual.
- Nombre personalizado.
- Horas objetivo.
- Seguimiento de avance.
- Tiempo invertido en la meta.
- Áreas y objetivos jerárquicos en la base de datos.
- Relación entre metas, proyectos y tareas en el modelo de datos.

### 2.7 Reportes y estadísticas

- Periodos:
  - hoy;
  - semana;
  - mes;
  - año;
  - personalizado.
- Filtro por categoría.
- Tiempo registrado.
- Tiempo de foco.
- Tareas completadas y pendientes.
- Actividad diaria.
- Tiempo por categoría.
- Mapa de consistencia.
- Cumplimiento de rutinas.
- Balance planificado frente a registrado.
- Actividad de tareas y sesiones de foco.
- Gestión de categorías.
- Exportación CSV del reporte.

### 2.8 Ajustes y datos

- Tema claro, oscuro y sistema.
- Idioma español e inglés.
- Formato de fecha.
- Formato de hora de 12/24 horas.
- Inicio de semana en lunes.
- Notificaciones activadas/desactivadas.
- Modo compacto.
- Color de acento.
- Configuración de API key de OpenRouter.
- Exportación completa JSON.
- Restauración completa JSON.
- Exportación de tareas CSV.
- Exportación Markdown.
- Exportación ICS.
- Compartir archivos mediante el sistema operativo.

## 3. Capacidades internas conservadas

Estas capacidades se conservan como servicios, repositorios o datos internos,
pero no son módulos visibles de la navegación principal. Las pantallas legacy
que no tenían ruta ni consumidor fueron eliminadas.

### 3.1 Revisión

- Revisión diaria.
- Revisión semanal.
- Resumen de tareas completadas.
- Tiempo trabajado.
- Tiempo planificado.
- Tareas retrasadas.
- Plan sugerido para la semana.

### 3.2 Inteligencia artificial

- Estimación de tareas.
- Cliente compatible con OpenRouter.
- API key almacenada en almacenamiento seguro cuando está disponible.

### 3.3 Proyectos

- Repositorio de proyectos.
- Descripción, color, estado y fecha límite.
- Asociación con metas.
- Hitos.
- Progreso de hitos.

No existe todavía una pantalla de proyectos expuesta en la navegación principal.

## 4. Entidades persistidas

La base de datos local contiene estas familias de datos:

- Áreas, metas, proyectos y hitos.
- Estados, contextos, categorías, etiquetas y relaciones tarea-etiqueta.
- Tareas y reglas de recurrencia.
- Bloques de tiempo y plantillas de horario.
- Entradas de tiempo y categorías de actividad.
- Metas de tiempo por categoría.
- Sesiones Pomodoro.
- Hábitos, completados de hábitos, rutinas y completados de rutinas.
- Eventos de calendario y recordatorios.
- Notas y relaciones.
- Registros de energía.
- Reglas de automatización.
- Ajustes.
- Entradas de diario.

## 5. Módulos legacy eliminados

Se eliminaron las pantallas sin ruta ni consumidor:

- `features/energy/*`;
- `features/inbox/inbox_screen.dart`;
- `features/reminders/reminders_screen.dart`;
- `features/ai/ai_assistant_screen.dart`;
- `features/ai/what_now_card.dart`;
- `features/habits/habits_screen.dart`;
- `features/pomodoro/focus_screen.dart`.

Los servicios reutilizables y la persistencia relacionada se conservaron cuando
todavía tienen pruebas, dependencias o valor para futuras integraciones.

## 6. Problemas de estructura detectados

1. La navegación principal mezcla dominios completos con subfunciones.
2. Hay 15+ pantallas implementadas sin acceso normal desde la UI.
3. `features/energy` contiene energía, bienestar, priorización, diario,
   automatizaciones, relaciones y perfil; son dominios distintos.
4. Foco y tracking están correctamente relacionados, pero conviene nombrar el
   módulo como `Foco y tiempo`, no solo Pomodoro.
5. Rutinas, hábitos y horarios están relacionados, pero no son exactamente la
   misma cosa.
6. Proyectos existen en datos/repositorios, pero no tienen una experiencia de
   usuario completa.
7. La IA aparece como servicio, captura y asistente, pero no como módulo
   navegable coherente.
8. La exportación/backup está en Ajustes, aunque es una capacidad transversal de
   datos.
9. Hay duplicidad conceptual entre calendario, agenda, bloques y horarios.
10. `FocusScreen`, `PrioritizeScreen` y `WellbeingScreen` son compositores
    preparados para módulos, pero dos de ellos no están conectados al router.

