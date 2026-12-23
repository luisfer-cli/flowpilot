import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/utils/id.dart';
import '../../../data/local/database.dart';

Future<void> showCategoryManager(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _CategoryManagerDialog(),
  );
}

class _CategoryManagerDialog extends ConsumerWidget {
  const _CategoryManagerDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(globalCategoriesProvider).valueOrNull ?? const <Category>[];
    return AlertDialog(
      title: const Text('Categorías globales'),
      content: SizedBox(
        width: 380,
        child: categories.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Aún no hay categorías.'),
              )
            : ListView.separated(
                shrinkWrap: true,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  final color = Color(category.color);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: color.withValues(alpha: .16),
                      child: Icon(
                        categoryIcon(category.icon),
                        size: 19,
                        color: color,
                      ),
                    ),
                    title: Text(category.name),
                    subtitle: const Text('Toca para editar'),
                    onTap: () =>
                        _editCategory(context, ref, category: category),
                    trailing: IconButton(
                      tooltip: 'Eliminar categoría',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteCategory(context, ref, category),
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        FilledButton.icon(
          onPressed: () => _editCategory(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('Agregar'),
        ),
      ],
    );
  }

  Future<void> _editCategory(
    BuildContext context,
    WidgetRef ref, {
    Category? category,
  }) async {
    var name = category?.name ?? '';
    var color = category?.color ?? _categoryColors.first;
    var icon = category?.icon ?? _categoryIcons.first.name;
    final result = await showDialog<({String name, int color, String icon})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            category == null ? 'Nueva categoría' : 'Editar categoría',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nombre'),
                onChanged: (value) => name = value,
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ícono',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final selected = await showDialog<String>(
                    context: context,
                    builder: (_) => _CategoryIconPicker(selected: icon),
                  );
                  if (selected != null) setState(() => icon = selected);
                },
                icon: Icon(categoryIcon(icon)),
                label: const Text('Explorar íconos'),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Color',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final value in _categoryColors)
                    InkWell(
                      onTap: () => setState(() => color = value),
                      borderRadius: BorderRadius.circular(20),
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: Color(value),
                        child: color == value
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final value = name.trim();
                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, (
                    name: value,
                    color: color,
                    icon: icon,
                  ));
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    final repository = ref.read(categoryRepositoryProvider);
    if (category == null) {
      await repository.insert(
        CategoriesCompanion.insert(
          id: generateId(),
          name: result.name,
          color: Value(result.color),
          icon: Value(result.icon),
        ),
      );
    } else {
      await repository.update(
        category.id,
        CategoriesCompanion(
          name: Value(result.name),
          color: Value(result.color),
          icon: Value(result.icon),
        ),
      );
    }
  }

  Future<void> _deleteCategory(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar categoría'),
        content: Text(
          'Las asociaciones de «${category.name}» quedarán vacías.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(categoryRepositoryProvider).delete(category.id);
    }
  }
}

const _categoryColors = [
  0xFF5B8DEF,
  0xFF8E9AAF,
  0xFF26A69A,
  0xFFEF8354,
  0xFFE85D75,
  0xFF9B5DE5,
  0xFFF2C14E,
  0xFF4D908E,
];

IconData categoryIcon(String? name) =>
    _categoryIcons.where((item) => item.name == name).firstOrNull?.icon ??
    Icons.category_outlined;

class _CategoryIconPicker extends StatefulWidget {
  const _CategoryIconPicker({required this.selected});
  final String selected;

  @override
  State<_CategoryIconPicker> createState() => _CategoryIconPickerState();
}

class _CategoryIconPickerState extends State<_CategoryIconPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.toLowerCase().trim();
    final matches = _categoryIcons
        .where(
          (item) =>
              query.isEmpty ||
              item.label.toLowerCase().contains(query) ||
              item.name.toLowerCase().contains(query),
        )
        .toList();
    return AlertDialog(
      title: const Text('Elegir ícono'),
      content: SizedBox(
        width: 480,
        height: 460,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Buscar entre cientos de íconos',
                hintText: 'Ej. comida, salud, dinero…',
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: matches.isEmpty
                  ? const Center(child: Text('No se encontraron íconos.'))
                  : GridView.builder(
                      itemCount: matches.length,
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 76,
                            mainAxisExtent: 76,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 4,
                          ),
                      itemBuilder: (context, index) {
                        final item = matches[index];
                        final selected = item.name == widget.selected;
                        return Tooltip(
                          message: item.label,
                          child: IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor: selected
                                  ? Theme.of(context)
                                        .colorScheme
                                        .secondaryContainer
                                  : null,
                            ),
                            onPressed: () => Navigator.pop(context, item.name),
                            icon: Icon(item.icon, semanticLabel: item.label),
                          ),
                        );
                      },
                    ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('${matches.length} íconos disponibles'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}

const _categoryIcons = <({String name, String label, IconData icon})>[
  (name: 'category', label: 'General', icon: Icons.category_outlined),
  (name: 'work', label: 'Trabajo', icon: Icons.work_outline),
  (name: 'business', label: 'Empresa', icon: Icons.business_outlined),
  (name: 'briefcase', label: 'Maletín', icon: Icons.business_center_outlined),
  (name: 'meeting', label: 'Reunión', icon: Icons.groups_outlined),
  (name: 'person', label: 'Personal', icon: Icons.person_outline),
  (name: 'people', label: 'Personas', icon: Icons.people_outline),
  (name: 'school', label: 'Estudio', icon: Icons.school_outlined),
  (name: 'book', label: 'Libro', icon: Icons.menu_book_outlined),
  (name: 'library', label: 'Biblioteca', icon: Icons.local_library_outlined),
  (name: 'science', label: 'Ciencia', icon: Icons.science_outlined),
  (name: 'code', label: 'Programación', icon: Icons.code),
  (name: 'computer', label: 'Computadora', icon: Icons.computer_outlined),
  (name: 'phone', label: 'Teléfono', icon: Icons.phone_android_outlined),
  (name: 'design', label: 'Diseño', icon: Icons.design_services_outlined),
  (name: 'build', label: 'Construcción', icon: Icons.build_outlined),
  (name: 'home', label: 'Hogar', icon: Icons.home_outlined),
  (name: 'cleaning', label: 'Limpieza', icon: Icons.cleaning_services_outlined),
  (name: 'kitchen', label: 'Cocina', icon: Icons.kitchen_outlined),
  (name: 'bed', label: 'Dormir', icon: Icons.bed_outlined),
  (name: 'garden', label: 'Jardín', icon: Icons.yard_outlined),
  (name: 'pets', label: 'Mascotas', icon: Icons.pets_outlined),
  (name: 'fitness', label: 'Ejercicio', icon: Icons.fitness_center),
  (name: 'run', label: 'Correr', icon: Icons.directions_run),
  (name: 'walk', label: 'Caminar', icon: Icons.directions_walk),
  (name: 'bike', label: 'Bicicleta', icon: Icons.directions_bike),
  (name: 'swim', label: 'Natación', icon: Icons.pool_outlined),
  (name: 'sports', label: 'Deportes', icon: Icons.sports_outlined),
  (name: 'football', label: 'Fútbol', icon: Icons.sports_soccer),
  (name: 'basketball', label: 'Baloncesto', icon: Icons.sports_basketball),
  (name: 'tennis', label: 'Tenis', icon: Icons.sports_tennis),
  (name: 'health', label: 'Salud', icon: Icons.health_and_safety_outlined),
  (name: 'medical', label: 'Médico', icon: Icons.medical_services_outlined),
  (name: 'favorite', label: 'Favorito', icon: Icons.favorite_border),
  (name: 'selfcare', label: 'Autocuidado', icon: Icons.spa_outlined),
  (name: 'food', label: 'Comida', icon: Icons.restaurant_outlined),
  (name: 'coffee', label: 'Café', icon: Icons.local_cafe_outlined),
  (name: 'restaurant', label: 'Restaurante', icon: Icons.restaurant_menu),
  (name: 'cake', label: 'Postre', icon: Icons.cake_outlined),
  (name: 'drink', label: 'Bebida', icon: Icons.local_drink_outlined),
  (name: 'shopping', label: 'Compras', icon: Icons.shopping_bag_outlined),
  (name: 'cart', label: 'Carrito', icon: Icons.shopping_cart_outlined),
  (name: 'money', label: 'Dinero', icon: Icons.payments_outlined),
  (
    name: 'finance',
    label: 'Finanzas',
    icon: Icons.account_balance_wallet_outlined,
  ),
  (name: 'bank', label: 'Banco', icon: Icons.account_balance_outlined),
  (name: 'credit', label: 'Tarjeta', icon: Icons.credit_card_outlined),
  (name: 'travel', label: 'Viaje', icon: Icons.flight_outlined),
  (name: 'car', label: 'Auto', icon: Icons.directions_car_outlined),
  (name: 'train', label: 'Tren', icon: Icons.train_outlined),
  (name: 'bus', label: 'Autobús', icon: Icons.directions_bus_outlined),
  (name: 'boat', label: 'Barco', icon: Icons.directions_boat_outlined),
  (name: 'hotel', label: 'Hotel', icon: Icons.hotel_outlined),
  (name: 'map', label: 'Mapa', icon: Icons.map_outlined),
  (name: 'music', label: 'Música', icon: Icons.music_note_outlined),
  (name: 'headphones', label: 'Auriculares', icon: Icons.headphones_outlined),
  (name: 'movie', label: 'Película', icon: Icons.movie_outlined),
  (name: 'camera', label: 'Fotografía', icon: Icons.camera_alt_outlined),
  (name: 'paint', label: 'Arte', icon: Icons.palette_outlined),
  (name: 'theater', label: 'Teatro', icon: Icons.theater_comedy_outlined),
  (name: 'game', label: 'Videojuegos', icon: Icons.sports_esports_outlined),
  (name: 'podcast', label: 'Podcast', icon: Icons.podcasts_outlined),
  (name: 'write', label: 'Escritura', icon: Icons.edit_note_outlined),
  (name: 'journal', label: 'Diario', icon: Icons.book_outlined),
  (name: 'task', label: 'Tarea', icon: Icons.task_alt_outlined),
  (name: 'check', label: 'Completado', icon: Icons.check_circle_outline),
  (name: 'target', label: 'Objetivo', icon: Icons.flag_outlined),
  (name: 'star', label: 'Estrella', icon: Icons.star_border),
  (name: 'idea', label: 'Idea', icon: Icons.lightbulb_outline),
  (name: 'event', label: 'Evento', icon: Icons.event_outlined),
  (name: 'calendar', label: 'Calendario', icon: Icons.calendar_month_outlined),
  (name: 'clock', label: 'Tiempo', icon: Icons.schedule),
  (name: 'timer', label: 'Temporizador', icon: Icons.timer_outlined),
  (name: 'alarm', label: 'Alarma', icon: Icons.alarm_outlined),
  (name: 'weather', label: 'Clima', icon: Icons.wb_sunny_outlined),
  (name: 'sun', label: 'Sol', icon: Icons.sunny),
  (name: 'moon', label: 'Noche', icon: Icons.nightlight_outlined),
  (name: 'nature', label: 'Naturaleza', icon: Icons.nature_outlined),
  (name: 'tree', label: 'Árbol', icon: Icons.park_outlined),
  (name: 'flower', label: 'Flores', icon: Icons.local_florist_outlined),
  (name: 'water', label: 'Agua', icon: Icons.water_drop_outlined),
  (name: 'mountain', label: 'Montaña', icon: Icons.terrain_outlined),
  (name: 'eco', label: 'Ecología', icon: Icons.eco_outlined),
  (name: 'family', label: 'Familia', icon: Icons.family_restroom_outlined),
  (name: 'child', label: 'Niños', icon: Icons.child_care_outlined),
  (name: 'celebration', label: 'Celebración', icon: Icons.celebration_outlined),
  (name: 'gift', label: 'Regalo', icon: Icons.card_giftcard_outlined),
  (name: 'chat', label: 'Conversación', icon: Icons.chat_bubble_outline),
  (name: 'mail', label: 'Correo', icon: Icons.mail_outline),
  (name: 'call', label: 'Llamada', icon: Icons.call_outlined),
  (name: 'social', label: 'Redes sociales', icon: Icons.public_outlined),
  (name: 'language', label: 'Idiomas', icon: Icons.language_outlined),
  (name: 'translate', label: 'Traducción', icon: Icons.translate_outlined),
  (
    name: 'volunteer',
    label: 'Voluntariado',
    icon: Icons.volunteer_activism_outlined,
  ),
  (name: 'church', label: 'Espiritualidad', icon: Icons.church_outlined),
  (
    name: 'meditation',
    label: 'Meditación',
    icon: Icons.self_improvement_outlined,
  ),
  (name: 'security', label: 'Seguridad', icon: Icons.shield_outlined),
  (name: 'tools', label: 'Herramientas', icon: Icons.handyman_outlined),
  (
    name: 'repair',
    label: 'Reparación',
    icon: Icons.home_repair_service_outlined,
  ),
  (name: 'lightning', label: 'Energía', icon: Icons.bolt_outlined),
  (name: 'rocket', label: 'Lanzamiento', icon: Icons.rocket_launch_outlined),
  (name: 'analytics', label: 'Análisis', icon: Icons.analytics_outlined),
  (name: 'chart', label: 'Gráficos', icon: Icons.bar_chart_outlined),
  (name: 'strategy', label: 'Estrategia', icon: Icons.psychology_outlined),
  (name: 'support', label: 'Soporte', icon: Icons.support_agent_outlined),
  (name: 'cloud', label: 'Nube', icon: Icons.cloud_outlined),
  (name: 'download', label: 'Descargas', icon: Icons.download_outlined),
  (name: 'upload', label: 'Subidas', icon: Icons.upload_outlined),
  (name: 'archive', label: 'Archivo', icon: Icons.archive_outlined),
  (name: 'folder', label: 'Carpeta', icon: Icons.folder_outlined),
  (name: 'label', label: 'Etiqueta', icon: Icons.label_outline),
  (name: 'bookmark', label: 'Marcador', icon: Icons.bookmark_border),
  (name: 'link', label: 'Enlace', icon: Icons.link_outlined),
  (name: 'visibility', label: 'Revisión', icon: Icons.visibility_outlined),
  (
    name: 'notifications',
    label: 'Notificaciones',
    icon: Icons.notifications_outlined,
  ),
  (name: 'settings', label: 'Configuración', icon: Icons.settings_outlined),
  (name: 'lock', label: 'Privado', icon: Icons.lock_outline),
  (name: 'key', label: 'Clave', icon: Icons.key_outlined),
  (name: 'location', label: 'Ubicación', icon: Icons.location_on_outlined),
  (name: 'store', label: 'Tienda', icon: Icons.store_outlined),
  (name: 'factory', label: 'Producción', icon: Icons.factory_outlined),
  (name: 'construction', label: 'Obra', icon: Icons.construction_outlined),
  (name: 'science2', label: 'Laboratorio', icon: Icons.biotech_outlined),
  (name: 'news', label: 'Noticias', icon: Icons.newspaper_outlined),
  (name: 'article', label: 'Artículo', icon: Icons.article_outlined),
  (name: 'quiz', label: 'Cuestionario', icon: Icons.quiz_outlined),
  (name: 'language2', label: 'Aprendizaje', icon: Icons.auto_stories_outlined),
  (
    name: 'accessibility',
    label: 'Accesibilidad',
    icon: Icons.accessibility_new,
  ),
  (name: 'chair', label: 'Pausa', icon: Icons.chair_outlined),
  (name: 'luggage', label: 'Equipaje', icon: Icons.luggage_outlined),
  (name: 'coffee2', label: 'Descanso', icon: Icons.coffee_outlined),
  (
    name: 'smile',
    label: 'Bienestar',
    icon: Icons.sentiment_satisfied_alt_outlined,
  ),
  (name: 'mood', label: 'Ánimo', icon: Icons.mood_outlined),
  (name: 'sunset', label: 'Atardecer', icon: Icons.wb_twilight_outlined),
  (name: 'night', label: 'Sueño', icon: Icons.bedtime_outlined),
  (name: 'stethoscope', label: 'Consulta', icon: Icons.medication_outlined),
  (name: 'nutrition', label: 'Nutrición', icon: Icons.egg_alt_outlined),
  (
    name: 'restaurant2',
    label: 'Alimentación',
    icon: Icons.lunch_dining_outlined,
  ),
  (name: 'delivery', label: 'Entrega', icon: Icons.local_shipping_outlined),
  (name: 'ticket', label: 'Entrada', icon: Icons.confirmation_number_outlined),
  (name: 'museum', label: 'Museo', icon: Icons.museum_outlined),
  (name: 'beach', label: 'Playa', icon: Icons.beach_access_outlined),
  (name: 'camping', label: 'Camping', icon: Icons.cabin_outlined),
  (name: 'camera2', label: 'Video', icon: Icons.videocam_outlined),
  (name: 'print', label: 'Impresión', icon: Icons.print_outlined),
  (name: 'wifi', label: 'Internet', icon: Icons.wifi_outlined),
  (name: 'storage', label: 'Almacenamiento', icon: Icons.storage_outlined),
  (name: 'database', label: 'Datos', icon: Icons.dns_outlined),
  (name: 'terminal', label: 'Terminal', icon: Icons.terminal_outlined),
  (name: 'devices', label: 'Dispositivos', icon: Icons.devices_outlined),
  (name: 'watch', label: 'Reloj', icon: Icons.watch_outlined),
  (name: 'battery', label: 'Batería', icon: Icons.battery_full_outlined),
  (
    name: 'electric',
    label: 'Electricidad',
    icon: Icons.electrical_services_outlined,
  ),
  (name: 'recycling', label: 'Reciclaje', icon: Icons.recycling_outlined),
  (name: 'fire', label: 'Urgente', icon: Icons.local_fire_department_outlined),
  (name: 'warning', label: 'Importante', icon: Icons.priority_high),
  (name: 'info', label: 'Información', icon: Icons.info_outline),
  (name: 'question', label: 'Ayuda', icon: Icons.help_outline),
  (name: 'favorite2', label: 'Amor', icon: Icons.volunteer_activism_outlined),
  (name: 'handshake', label: 'Colaboración', icon: Icons.handshake_outlined),
  (name: 'diversity', label: 'Comunidad', icon: Icons.diversity_3_outlined),
  (name: 'podium', label: 'Presentación', icon: Icons.co_present_outlined),
  (name: 'mic', label: 'Audio', icon: Icons.mic_none_outlined),
  (name: 'edit', label: 'Edición', icon: Icons.edit_outlined),
  (name: 'brush', label: 'Manualidades', icon: Icons.brush_outlined),
  (
    name: 'architecture',
    label: 'Arquitectura',
    icon: Icons.architecture_outlined,
  ),
  (name: 'design2', label: 'Creatividad', icon: Icons.auto_awesome_outlined),
  (name: 'favorite3', label: 'Corazón', icon: Icons.favorite_outline),
  (name: 'diamond', label: 'Premium', icon: Icons.diamond_outlined),
  (name: 'trophy', label: 'Logro', icon: Icons.emoji_events_outlined),
  (name: 'medal', label: 'Medalla', icon: Icons.military_tech_outlined),
  (name: 'flag', label: 'Bandera', icon: Icons.outlined_flag),
  (name: 'pin', label: 'Fijado', icon: Icons.push_pin_outlined),
  (name: 'timer2', label: 'Cronómetro', icon: Icons.av_timer_outlined),
  (name: 'hourglass', label: 'Espera', icon: Icons.hourglass_empty_outlined),
  (name: 'repeat', label: 'Rutina', icon: Icons.repeat_outlined),
  (name: 'sync', label: 'Sincronizar', icon: Icons.sync_outlined),
  (
    name: 'notifications2',
    label: 'Recordatorio',
    icon: Icons.notification_important_outlined,
  ),
  (name: 'checklist', label: 'Lista', icon: Icons.checklist_outlined),
  (name: 'view', label: 'Planificación', icon: Icons.view_kanban_outlined),
  (name: 'layers', label: 'Proyecto', icon: Icons.layers_outlined),
  (name: 'workspaces', label: 'Equipo', icon: Icons.workspaces_outlined),
  (name: 'account', label: 'Cuenta', icon: Icons.account_circle_outlined),
  (name: 'contacts', label: 'Contactos', icon: Icons.contacts_outlined),
  (name: 'share', label: 'Compartir', icon: Icons.share_outlined),
  (name: 'forum', label: 'Foro', icon: Icons.forum_outlined),
  (name: 'feedback', label: 'Comentarios', icon: Icons.feedback_outlined),
  (name: 'emoji', label: 'Diversión', icon: Icons.emoji_emotions_outlined),
  (name: 'celebration2', label: 'Fiesta', icon: Icons.party_mode_outlined),
  (name: 'palette', label: 'Color', icon: Icons.color_lens_outlined),
  (name: 'brush2', label: 'Ilustración', icon: Icons.draw_outlined),
  (name: 'photo', label: 'Imagen', icon: Icons.image_outlined),
  (name: 'video', label: 'Contenido', icon: Icons.video_library_outlined),
  (name: 'headphones2', label: 'Escuchar', icon: Icons.headset_mic_outlined),
  (name: 'piano', label: 'Instrumento', icon: Icons.piano_outlined),
  (name: 'radio', label: 'Radio', icon: Icons.radio_outlined),
  (name: 'podcast2', label: 'Grabación', icon: Icons.graphic_eq_outlined),
  (name: 'flight', label: 'Aviación', icon: Icons.airplanemode_active_outlined),
  (name: 'bike2', label: 'Transporte', icon: Icons.two_wheeler_outlined),
  (name: 'navigation', label: 'Ruta', icon: Icons.navigation_outlined),
  (name: 'map2', label: 'Exploración', icon: Icons.explore_outlined),
  (name: 'camping2', label: 'Aventura', icon: Icons.hiking_outlined),
  (name: 'sun2', label: 'Exterior', icon: Icons.outdoor_grill_outlined),
  (name: 'weather2', label: 'Lluvia', icon: Icons.umbrella_outlined),
  (name: 'snow', label: 'Invierno', icon: Icons.ac_unit_outlined),
  (name: 'pet', label: 'Animal', icon: Icons.cruelty_free_outlined),
  (name: 'horse', label: 'Caballo', icon: Icons.pets_outlined),
  (name: 'bird', label: 'Aves', icon: Icons.flutter_dash_outlined),
  (name: 'fish', label: 'Pesca', icon: Icons.phishing_outlined),
  (name: 'food2', label: 'Huerto', icon: Icons.grass_outlined),
  (name: 'flower2', label: 'Planta', icon: Icons.eco_outlined),
  (name: 'water2', label: 'Hidratación', icon: Icons.water_outlined),
  (name: 'meditation2', label: 'Yoga', icon: Icons.self_improvement),
  (name: 'heart', label: 'Terapia', icon: Icons.psychology_alt_outlined),
  (name: 'mind', label: 'Mental', icon: Icons.psychology_outlined),
  (name: 'blood', label: 'Primeros auxilios', icon: Icons.bloodtype_outlined),
  (name: 'pill', label: 'Medicamentos', icon: Icons.medication_liquid_outlined),
  (name: 'scale', label: 'Progreso', icon: Icons.monitor_weight_outlined),
  (
    name: 'nutrition2',
    label: 'Desayuno',
    icon: Icons.breakfast_dining_outlined,
  ),
  (name: 'dessert', label: 'Panadería', icon: Icons.bakery_dining_outlined),
  (name: 'dinner', label: 'Cena', icon: Icons.dinner_dining_outlined),
  (name: 'lunch', label: 'Almuerzo', icon: Icons.lunch_dining_outlined),
  (
    name: 'takeout',
    label: 'Comida para llevar',
    icon: Icons.takeout_dining_outlined,
  ),
  (name: 'ice', label: 'Helado', icon: Icons.icecream_outlined),
  (name: 'wine', label: 'Celebrar', icon: Icons.wine_bar_outlined),
  (name: 'local', label: 'Local', icon: Icons.location_city_outlined),
  (name: 'apartment', label: 'Apartamento', icon: Icons.apartment_outlined),
  (
    name: 'construction2',
    label: 'Mantenimiento',
    icon: Icons.plumbing_outlined,
  ),
  (
    name: 'factory2',
    label: 'Industria',
    icon: Icons.precision_manufacturing_outlined,
  ),
  (name: 'shipping', label: 'Logística', icon: Icons.inventory_2_outlined),
  (name: 'receipt', label: 'Recibo', icon: Icons.receipt_long_outlined),
  (name: 'tax', label: 'Impuestos', icon: Icons.request_quote_outlined),
  (name: 'savings', label: 'Ahorro', icon: Icons.savings_outlined),
  (name: 'invest', label: 'Inversión', icon: Icons.trending_up_outlined),
  (name: 'wallet', label: 'Presupuesto', icon: Icons.wallet_outlined),
  (name: 'sell', label: 'Venta', icon: Icons.sell_outlined),
  (name: 'campaign', label: 'Marketing', icon: Icons.campaign_outlined),
  (name: 'ads', label: 'Publicidad', icon: Icons.ads_click_outlined),
  (name: 'web', label: 'Web', icon: Icons.web_outlined),
  (name: 'cloud2', label: 'Tecnología', icon: Icons.memory_outlined),
  (
    name: 'ai',
    label: 'Inteligencia artificial',
    icon: Icons.smart_toy_outlined,
  ),
  (name: 'bug', label: 'Depuración', icon: Icons.bug_report_outlined),
  (name: 'terminal2', label: 'Desarrollo', icon: Icons.developer_mode_outlined),
  (name: 'devices2', label: 'Electrónica', icon: Icons.devices_other_outlined),
  (name: 'smartphone', label: 'Móvil', icon: Icons.smartphone_outlined),
  (name: 'tablet', label: 'Tablet', icon: Icons.tablet_outlined),
  (name: 'tv', label: 'Televisión', icon: Icons.tv_outlined),
  (name: 'speaker', label: 'Altavoz', icon: Icons.speaker_outlined),
  (name: 'print2', label: 'Impresora', icon: Icons.print_outlined),
  (name: 'router', label: 'Red', icon: Icons.router_outlined),
  (name: 'storage2', label: 'Servidor', icon: Icons.storage_outlined),
];
