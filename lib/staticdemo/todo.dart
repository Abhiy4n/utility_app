import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/seeds.dart';
import '../models/todo.dart';
import '../providers/database_providers.dart';
import '../utils/formatters.dart';
import '../widgets/form_sheet.dart';

const _primary = Color(0xFF2036BD);
const _background = Color(0xFFF8F9FA);
const _text = Color(0xFF191C1D);
const _muted = Color(0xFF60616D);
const _success = Color(0xFF00714D);

class TodoHeader extends StatelessWidget {
  const TodoHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 72,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white.withValues(alpha: 0.94),
      titleSpacing: 20,
      title: const Row(
        children: [
          _TodoMark(),
          SizedBox(width: 10),
          Text(
            'Todos',
            style: TextStyle(
              color: _primary,
              fontSize: 22,
              height: 28 / 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 20),
          child: Semantics(
            button: true,
            label: 'Profile',
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFFFD3C7), Color(0xFFBBC3FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 0,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Color(0xFF5B3A42),
                size: 25,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TodoMark extends StatelessWidget {
  const _TodoMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EBFF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.done_all_rounded, color: _primary, size: 20),
    );
  }
}

class TodoPage extends ConsumerStatefulWidget {
  const TodoPage({super.key});

  @override
  ConsumerState<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends ConsumerState<TodoPage> {
  int _selectedTab = 0;

  TodoItem _toTodoItem(TodoRecord record) {
    TodoPriority priority;
    try {
      priority = TodoPriority.values.byName(record.priority);
    } catch (_) {
      priority = TodoPriority.medium;
    }

    return TodoItem(
      id: record.id,
      title: record.title,
      description: record.description ?? '',
      timing: formatTodoTiming(record.dueAt),
      priority: priority,
      leadingIcon: iconFromKey(
        record.iconKey,
        fallback: Icons.task_alt_rounded,
      ),
      isCompleted: record.isCompleted,
    );
  }

  Future<void> _toggleTask(String id) async {
    await ref.read(todoRepositoryProvider).toggleCompleted(id);
  }

  Future<void> _showAddTaskSheet() async {
    final draft = await showModalBottomSheet<_NewTaskDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _AddTaskSheet(),
    );

    if (draft != null && mounted) {
      await ref.read(todoRepositoryProvider).insert(
            title: draft.title,
            description: draft.description,
            priority: draft.priority.name,
            iconKey: iconKeyFromIcon(Icons.schedule_rounded),
          );
      setState(() => _selectedTab = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(todoTabProvider(_selectedTab));
    final visibleTasks = tasksAsync.maybeWhen(
      data: (records) => records.map(_toTodoItem).toList(),
      orElse: () => <TodoItem>[],
    );

    return ColoredBox(
      color: _background,
      child: SafeArea(
        top: false,
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: _TodoTabs(
                    selectedIndex: _selectedTab,
                    onChanged: (index) => setState(() => _selectedTab = index),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: visibleTasks.isEmpty
                        ? _EmptyTodoState(
                            key: ValueKey('empty-$_selectedTab'),
                            completedTab: _selectedTab == 2,
                          )
                        : ListView.separated(
                            key: ValueKey('list-$_selectedTab'),
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
                            itemCount: visibleTasks.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final task = visibleTasks[index];
                              return TodoCard(
                                task: task,
                                onToggle: () => _toggleTask(task.id),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
            Positioned(
              right: 20,
              bottom: 48,
              child: _Pressable(
                onTap: _showAddTaskSheet,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _primary,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x382036BD),
                        blurRadius: 20,
                        offset: Offset(0, 9),
                      ),
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoTabs extends StatelessWidget {
  const _TodoTabs({required this.selectedIndex, required this.onChanged});

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = ['Today', 'Upcoming', 'Completed'];

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEEEF),
        borderRadius: BorderRadius.circular(26),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / labels.length;

          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: tabWidth * selectedIndex,
                top: 0,
                bottom: 0,
                width: tabWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x10000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(labels.length, (index) {
                  final selected = selectedIndex == index;
                  return Expanded(
                    child: Semantics(
                      selected: selected,
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => onChanged(index),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: TextStyle(
                              color: selected ? _text : _muted,
                              fontSize: 15,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                            child: Text(labels[index]),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class TodoCard extends StatefulWidget {
  const TodoCard({super.key, required this.task, required this.onToggle});

  final TodoItem task;
  final VoidCallback onToggle;

  @override
  State<TodoCard> createState() => _TodoCardState();
}

class _TodoCardState extends State<TodoCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final priorityStyle = task.priority.style;

    return _Pressable(
      onTap: () => setState(() => _expanded = !_expanded),
      child: AnimatedOpacity(
        opacity: task.isCompleted ? 0.68 : 1,
        duration: const Duration(milliseconds: 180),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                checked: task.isCompleted,
                label: 'Mark ${task.title} complete',
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onToggle,
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: task.isCompleted
                              ? _primary
                              : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: task.isCompleted
                                ? _primary
                                : const Color(0xFF8C8D99),
                          ),
                        ),
                        child: AnimatedScale(
                          scale: task.isCompleted ? 1 : 0.25,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          child: AnimatedOpacity(
                            opacity: task.isCompleted ? 1 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            maxLines: _expanded ? null : 1,
                            overflow: _expanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            style: TextStyle(
                              color: task.isCompleted ? _muted : _text,
                              fontSize: 16,
                              height: 22 / 16,
                              fontWeight: FontWeight.w500,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: priorityStyle.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            priorityStyle.label,
                            style: TextStyle(
                              color: priorityStyle.foreground,
                              fontSize: 10,
                              height: 12 / 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            task.leadingIcon,
                            size: 15,
                            color: _muted,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topLeft,
                            child: Text(
                              task.description,
                              maxLines: _expanded ? null : 1,
                              overflow: _expanded
                                  ? TextOverflow.visible
                                  : TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 13,
                                height: 19 / 13,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: _expanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: _muted,
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _expanded
                          ? Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Wrap(
                                  spacing: 16,
                                  runSpacing: 10,
                                  children: [
                                    _TaskDetail(
                                      icon: Icons.flag_outlined,
                                      label: 'Status',
                                      value: task.isCompleted
                                          ? 'Completed'
                                          : 'Active',
                                    ),
                                    _TaskDetail(
                                      icon: Icons.schedule_rounded,
                                      label: 'Date & time',
                                      value: task.timing,
                                    ),
                                    if (task.isSynced)
                                      const _TaskDetail(
                                        icon: Icons.sync_rounded,
                                        label: 'Sync',
                                        value: 'Budget linked',
                                      ),
                                  ],
                                ),
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskDetail extends StatelessWidget {
  const _TaskDetail({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: _primary),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: _text,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyTodoState extends StatelessWidget {
  const _EmptyTodoState({super.key, required this.completedTab});

  final bool completedTab;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 108,
              height: 108,
              decoration: const BoxDecoration(
                color: Color(0xFFE8EBFF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.task_alt_rounded,
                color: _primary,
                size: 50,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              completedTab ? 'Nothing completed yet' : "You're all caught up!",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _text,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              completedTab
                  ? 'Finished tasks will appear here.'
                  : 'Enjoy your day or add a new task to keep the momentum going.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 14,
                height: 20 / 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewTaskDraft {
  const _NewTaskDraft({
    required this.title,
    required this.description,
    required this.priority,
  });

  final String title;
  final String description;
  final TodoPriority priority;
}

class _AddTaskSheet extends StatefulWidget {
  const _AddTaskSheet();

  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  TodoPriority _priority = TodoPriority.medium;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _addTask() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    Navigator.pop(
      context,
      _NewTaskDraft(
        title: title,
        description: _descriptionController.text.trim().isEmpty
            ? 'Personal task'
            : _descriptionController.text.trim(),
        priority: _priority,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FormSheetHandle(),
                const SizedBox(height: 20),
                const Text(
                  'Add a new task',
                  style: TextStyle(
                    color: _text,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _titleController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration('Task title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descriptionController,
                  minLines: 3,
                  maxLines: 6,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  decoration: _inputDecoration('Description'),
                ),
                const SizedBox(height: 18),
                const _FieldLabel('Priority'),
                const SizedBox(height: 8),
                SegmentedButton<TodoPriority>(
                  segments: TodoPriority.values
                      .map(
                        (priority) => ButtonSegment(
                          value: priority,
                          label: Text(priority.style.label),
                        ),
                      )
                      .toList(),
                  selected: {_priority},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) {
                    setState(() => _priority = selection.first);
                  },
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size(40, 44),
                    selectedBackgroundColor: const Color(0xFFE8EBFF),
                    selectedForegroundColor: _primary,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _addTask,
                    style: FilledButton.styleFrom(
                      backgroundColor: _primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Add task',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF3F4F5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _primary, width: 1.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: _muted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

enum TodoPriority {
  high,
  medium,
  low;

  PriorityStyle get style {
    return switch (this) {
      high => const PriorityStyle(
        label: 'High',
        foreground: Color(0xFF93000A),
        background: Color(0xFFFFDAD6),
      ),
      medium => const PriorityStyle(
        label: 'Med',
        foreground: _success,
        background: Color(0xFFB9F5D8),
      ),
      low => const PriorityStyle(
        label: 'Low',
        foreground: Color(0xFF565762),
        background: Color(0xFFE7E8E9),
      ),
    };
  }
}

class PriorityStyle {
  const PriorityStyle({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;
}

class TodoItem {
  const TodoItem({
    required this.id,
    required this.title,
    required this.description,
    required this.timing,
    required this.priority,
    required this.leadingIcon,
    this.isSynced = false,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String description;
  final String timing;
  final TodoPriority priority;
  final IconData leadingIcon;
  final bool isSynced;
  final bool isCompleted;

  TodoItem copyWith({bool? isCompleted}) {
    return TodoItem(
      id: id,
      title: title,
      description: description,
      timing: timing,
      priority: priority,
      leadingIcon: leadingIcon,
      isSynced: isSynced,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}
