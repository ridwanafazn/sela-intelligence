import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../../shared/widgets/dawn_background.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/soft_card.dart';
import '../../shared/widgets/soft_icon_button.dart';
import 'memory_models.dart';
import 'memory_repository.dart';

const _canvasSize = 1040.0;
const _center = Offset(_canvasSize / 2, _canvasSize / 2);

class MemoryGraphScreen extends ConsumerStatefulWidget {
  const MemoryGraphScreen({super.key});

  @override
  ConsumerState<MemoryGraphScreen> createState() => _MemoryGraphScreenState();
}

class _MemoryGraphScreenState extends ConsumerState<MemoryGraphScreen> {
  final TransformationController _controller = TransformationController();
  List<MemoryItem> _items = const [];
  Map<String, MemoryDetail> _details = const {};
  bool _loading = true;
  bool _initializedView = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = ref.read(memoryRepositoryProvider);
      final page = await repository.list(status: 'all', limit: 30);
      final details = <String, MemoryDetail>{};
      await Future.wait(
        page.items.map((item) async {
          try {
            details[item.id] = await repository.get(item.id);
          } catch (_) {
            // A single detail failure must not hide the graph.
          }
        }),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _items = page.items;
        _details = details;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.isUnauthenticated) {
        await ref.read(authControllerProvider.notifier).logout();
        return;
      }
      setState(() => _error = error.userMessage);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak bisa memuat grafik memory.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DawnBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    SoftIconButton(
                      icon: Icons.arrow_back,
                      tooltip: 'Kembali',
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Grafik memory',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    SoftIconButton(
                      icon: Icons.refresh,
                      tooltip: 'Muat ulang',
                      onPressed: _load,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: EmptyState(
                          icon: Icons.cloud_off_outlined,
                          title: 'Tidak bisa memuat grafik',
                          message: _error!,
                          action: OutlinedButton(
                            onPressed: _load,
                            child: const Text('Coba lagi'),
                          ),
                        ),
                      )
                    : _items.isEmpty
                    ? const EmptyState(
                        icon: Icons.hub_outlined,
                        title: 'Belum ada memory',
                        message: 'Grafik akan muncul setelah SELA memiliki memory tentangmu.',
                      )
                    : _buildGraph(theme),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGraph(ThemeData theme) {
    final graph = _MemoryGraphLayout.build(_items, _details);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: SoftCard(
            color: AppColors.surfaceAlt,
            shadow: false,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.touch_app_outlined, color: AppColors.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Cubit untuk memperbesar, geser untuk menjelajah, dan ketuk memory untuk membuka detail.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (!_initializedView) {
                _initializedView = true;
                final scale = math
                    .min(
                      constraints.maxWidth / _canvasSize,
                      constraints.maxHeight / _canvasSize,
                    )
                    .clamp(0.42, 0.82);
                final translateX =
                    (constraints.maxWidth - _canvasSize * scale) / 2;
                final translateY =
                    (constraints.maxHeight - _canvasSize * scale) / 2;
                _controller.value = Matrix4.identity()
                  ..translateByDouble(translateX, translateY, 0, 1)
                  ..scaleByDouble(scale, scale, 1, 1);
              }
              return InteractiveViewer(
                transformationController: _controller,
                constrained: false,
                boundaryMargin: const EdgeInsets.all(160),
                minScale: 0.3,
                maxScale: 2.4,
                child: SizedBox(
                  width: _canvasSize,
                  height: _canvasSize,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _GraphPainter(graph.edges)),
                      ),
                      for (final hub in graph.hubs)
                        Positioned(
                          left: hub.position.dx - 72,
                          top: hub.position.dy - 20,
                          child: _HubChip(hub: hub),
                        ),
                      for (final node in graph.nodes)
                        Positioned(
                          left: node.position.dx - node.diameter / 2,
                          top: node.position.dy - node.diameter / 2,
                          child: _MemoryNode(
                            node: node,
                            onTap: () async {
                              final changed = await context.push<bool>(
                                '/memories/${node.item.id}',
                              );
                              if (changed == true) {
                                await _load();
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _LegendDot(
                color: AppColors.primary,
                label: 'Memory (${graph.nodes.length})',
              ),
              _LegendDot(
                color: AppColors.error,
                label: 'Konflik (${graph.conflictCount})',
              ),
              _LegendDot(
                color: AppColors.outline,
                label: 'Kategori (${graph.hubs.length})',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HubChip extends StatelessWidget {
  const _HubChip({required this.hub});

  final _HubNode hub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 144,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: hub.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: hub.color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            hub.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${hub.count} memory',
            style: theme.textTheme.labelSmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _MemoryNode extends StatelessWidget {
  const _MemoryNode({required this.node, required this.onTap});

  final _MemoryNodeData node;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = node.item;
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label:
          '${item.content}. ${item.isSensitive ? 'Memory sensitif. ' : ''}'
          'Kategori ${item.category ?? 'lainnya'}. '
          '${item.sourceCount} sumber.',
      child: Tooltip(
        message: item.content,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(node.diameter),
            child: Container(
              width: node.diameter,
              height: node.diameter,
              decoration: BoxDecoration(
                color: item.isSensitive
                    ? AppColors.lavenderSoft
                    : AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: node.color.withValues(alpha: 0.65),
                  width: item.isCandidate ? 1.5 : 2.2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x16221F1C),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    _categoryIcon(item.category),
                    color: node.color,
                    size: node.diameter * 0.4,
                  ),
                  if (item.isSensitive)
                    const Positioned(
                      right: 4,
                      bottom: 4,
                      child: Icon(
                        Icons.lock_outline,
                        size: 13,
                        color: AppColors.primaryDeep,
                      ),
                    ),
                  if (item.sourceCount > 0)
                    Positioned(
                      right: 1,
                      top: 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: node.color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${item.sourceCount}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AppColors.muted),
        ),
      ],
    );
  }
}

class _MemoryGraphLayout {
  const _MemoryGraphLayout({
    required this.nodes,
    required this.hubs,
    required this.edges,
    required this.conflictCount,
  });

  final List<_MemoryNodeData> nodes;
  final List<_HubNode> hubs;
  final List<_GraphEdge> edges;
  final int conflictCount;

  static _MemoryGraphLayout build(
    List<MemoryItem> items,
    Map<String, MemoryDetail> details,
  ) {
    final groups = <String, List<MemoryItem>>{};
    for (final item in items) {
      final category = item.category?.trim().isNotEmpty == true
          ? item.category!.trim()
          : 'Lainnya';
      groups.putIfAbsent(category, () => []).add(item);
    }
    final categories = groups.keys.toList()..sort();
    final nodes = <_MemoryNodeData>[];
    final hubs = <_HubNode>[];
    final edges = <_GraphEdge>[];

    for (var hubIndex = 0; hubIndex < categories.length; hubIndex++) {
      final category = categories[hubIndex];
      final group = groups[category]!;
      final angle = -math.pi / 2 + hubIndex * 2 * math.pi / categories.length;
      final hubPosition =
          _center + Offset(math.cos(angle) * 268, math.sin(angle) * 268);
      final color = _categoryColor(category);
      hubs.add(
        _HubNode(
          label: category,
          count: group.length,
          position: hubPosition,
          color: color,
        ),
      );
      edges.add(
        _GraphEdge(from: _center, to: hubPosition, color: AppColors.outline),
      );

      for (var index = 0; index < group.length; index++) {
        final ring = index ~/ 8;
        final withinRing = index % 8;
        final inRing = math.min(8, group.length - ring * 8);
        final nodeAngle =
            -math.pi / 2 +
            withinRing * 2 * math.pi / inRing +
            ring * 0.45 +
            hubIndex * 0.2;
        final distance = 128 + ring * 84;
        final position =
            hubPosition +
            Offset(
              math.cos(nodeAngle) * distance,
              math.sin(nodeAngle) * distance,
            );
        final item = group[index];
        final diameter = 54 + math.min(item.sourceCount, 4) * 5.0;
        nodes.add(
          _MemoryNodeData(
            item: item,
            position: position,
            diameter: diameter,
            color: color,
          ),
        );
        edges.add(_GraphEdge(from: hubPosition, to: position, color: color));
      }
    }

    final nodeById = {for (final node in nodes) node.item.id: node};
    final conflictPairs = <String>{};
    for (final node in nodes) {
      final detail = details[node.item.id];
      if (detail == null) {
        continue;
      }
      for (final otherId in detail.conflictsWith) {
        final other = nodeById[otherId];
        if (other == null) {
          continue;
        }
        final key = [node.item.id, otherId]..sort();
        if (!conflictPairs.add(key.join('|'))) {
          continue;
        }
        edges.add(
          _GraphEdge(
            from: node.position,
            to: other.position,
            color: AppColors.error,
            dashed: true,
          ),
        );
      }
    }

    return _MemoryGraphLayout(
      nodes: nodes,
      hubs: hubs,
      edges: edges,
      conflictCount: conflictPairs.length,
    );
  }
}

class _MemoryNodeData {
  const _MemoryNodeData({
    required this.item,
    required this.position,
    required this.diameter,
    required this.color,
  });

  final MemoryItem item;
  final Offset position;
  final double diameter;
  final Color color;
}

class _HubNode {
  const _HubNode({
    required this.label,
    required this.count,
    required this.position,
    required this.color,
  });

  final String label;
  final int count;
  final Offset position;
  final Color color;
}

class _GraphEdge {
  const _GraphEdge({
    required this.from,
    required this.to,
    required this.color,
    this.dashed = false,
  });

  final Offset from;
  final Offset to;
  final Color color;
  final bool dashed;
}

class _GraphPainter extends CustomPainter {
  const _GraphPainter(this.edges);

  final List<_GraphEdge> edges;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (final edge in edges) {
      paint.color = edge.color.withValues(alpha: edge.dashed ? 0.75 : 0.45);
      if (edge.dashed) {
        _drawDashedLine(canvas, edge.from, edge.to, paint);
      } else {
        canvas.drawLine(edge.from, edge.to, paint);
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset from, Offset to, Paint paint) {
    const dash = 8.0;
    const gap = 6.0;
    final delta = to - from;
    final length = delta.distance;
    if (length == 0) {
      return;
    }
    final direction = delta / length;
    var distance = 0.0;
    while (distance < length) {
      final end = math.min(distance + dash, length);
      canvas.drawLine(
        from + direction * distance,
        from + direction * end,
        paint,
      );
      distance = end + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) {
    return oldDelegate.edges != edges;
  }
}

IconData _categoryIcon(String? category) {
  return switch (category?.toLowerCase()) {
    'pekerjaan' || 'karier' || 'work' => Icons.work_outline,
    'hubungan' || 'relationship' => Icons.people_outline,
    'kesehatan' || 'health' => Icons.favorite_border,
    'keluarga' || 'family' => Icons.home_outlined,
    'tujuan' || 'goal' => Icons.flag_outlined,
    'nilai' || 'value' => Icons.self_improvement_outlined,
    _ => Icons.psychology_outlined,
  };
}

Color _categoryColor(String category) {
  const palette = [
    AppColors.primary,
    AppColors.clay,
    Color(0xFF6B629E),
    Color(0xFF3F6B4F),
    Color(0xFF9A5B58),
    Color(0xFF4E6C8A),
  ];
  var hash = 0;
  for (final unit in category.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return palette[hash % palette.length];
}
