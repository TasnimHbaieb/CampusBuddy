import 'package:campus_buddy/models/ai_message.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/study_task.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/services/ai_context_service.dart';
import 'package:campus_buddy/services/ai_service.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/widgets/ai_chat_bubble.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:flutter/material.dart';

/// Écran de conversation de CampusBuddy AI.
///
/// L'écran ne contient pas de logique métier : il collecte la question,
/// délègue l'analyse à [AiService] et affiche une réponse normalisée.
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({this.service, this.clock, super.key});

  /// Permet d'injecter un moteur différent dans les tests.
  final AiService? service;

  /// Horloge injectable pour rendre les réponses testables.
  final DateTime Function()? clock;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  late final AiService _service;
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocus = FocusNode();
  final List<AiMessage> _messages = <AiMessage>[];
  bool _welcomeAdded = false;
  bool _isGenerating = false;
  String? _lastPrompt;
  int _messageCounter = 0;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? AiServiceFactory.create();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_welcomeAdded) return;
    _welcomeAdded = true;
    _messages.add(_welcomeMessage());
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  String _nextId(String prefix) => '$prefix-${_messageCounter++}';

  AiMessage _welcomeMessage() {
    final CampusDataController data = CampusDataScope.of(context);
    final AiContext snapshot = AiContextService.fromController(data, now: _now);
    final String firstName = snapshot.profile.name.trim().isEmpty
        ? ''
        : ', ${snapshot.profile.name.trim().split(RegExp(r'\s+')).first}';
    final int events = snapshot.upcomingEvents.length;
    final int tasks = snapshot.pendingTasks.length;
    final String eventsLabel = events == 0
        ? 'aucun événement à venir'
        : '$events événement${events > 1 ? 's' : ''} à venir';
    final String tasksLabel = tasks == 0
        ? 'aucune tâche en cours'
        : '$tasks tâche${tasks > 1 ? 's' : ''} en cours';

    return AiMessage(
      id: _nextId('welcome'),
      role: AiMessageRole.assistant,
      createdAt: _now,
      text:
          'Bonjour$firstName. Je suis CampusBuddy AI.\n\n'
          'Je vois $eventsLabel et $tasksLabel. Posez-moi une question sur '
          'les événements, vos centres d’intérêt ou l’organisation de votre '
          'planning.\n\n'
          'Mes réponses sont calculées à partir des données de l’application : '
          'je n’invente aucun événement, lieu ou horaire.',
      suggestions: const <String>[
        'Événements culturels',
        'Événements cette semaine',
        'Événements pour mes intérêts',
        'Quelle tâche en premier ?',
        'Organise mes tâches',
      ],
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? preset]) => _submit(preset, addUserMessage: true);

  Future<void> _submit(String? preset, {required bool addUserMessage}) async {
    if (_isGenerating) return;
    final String prompt = (preset ?? _inputController.text).trim();
    if (prompt.isEmpty) return;

    FocusScope.of(context).unfocus();
    _inputController.clear();
    final AiContext snapshot = AiContextService.fromController(
      CampusDataScope.of(context),
      now: _now,
    );
    final DateTime sentAt = _now;

    setState(() {
      if (addUserMessage) {
        _messages.add(
          AiMessage(
            id: _nextId('user'),
            role: AiMessageRole.user,
            text: prompt,
            createdAt: sentAt,
          ),
        );
      }
      _isGenerating = true;
      _lastPrompt = prompt;
    });
    _scrollToBottom();

    try {
      final AiResponse response = await _service.respond(
        prompt: prompt,
        context: snapshot,
        history: List<AiMessage>.of(_messages),
      );
      if (!mounted) return;
      if (response.isEmpty) {
        throw const AiServiceException(
          'La réponse reçue est vide. Reformulez votre question.',
        );
      }
      setState(() {
        _messages.add(
          AiMessage(
            id: _nextId('assistant'),
            role: AiMessageRole.assistant,
            text: response.text,
            createdAt: _now,
            events: response.events,
            plan: response.plan,
            suggestions: response.suggestions,
          ),
        );
        _isGenerating = false;
      });
    } on AiServiceException catch (error) {
      _showError(error.message);
    } on Object {
      _showError(
        'Une erreur inattendue est survenue pendant l’analyse. Réessayez.',
      );
    }
    _scrollToBottom();
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _isGenerating = false;
      _messages.add(
        AiMessage(
          id: _nextId('error'),
          role: AiMessageRole.assistant,
          text: message,
          createdAt: _now,
          isError: true,
        ),
      );
    });
  }

  void _retry() {
    final String? prompt = _lastPrompt;
    if (prompt == null) return;
    setState(() => _messages.removeWhere((message) => message.isError));
    _submit(prompt, addUserMessage: false);
  }

  void _resetConversation() {
    setState(() {
      _messages
        ..clear()
        ..add(_welcomeMessage());
      _isGenerating = false;
      _lastPrompt = null;
    });
  }

  void _applyPlan(AiMessage message) {
    final AiPlan? plan = message.plan;
    if (plan == null || message.planApplied) return;
    final CampusDataController data = CampusDataScope.of(context);
    if (!PermissionService.canManageProfile(data.currentUser)) {
      showAppSnackBar(
        context,
        'Les créneaux ne peuvent être ajoutés que depuis une session étudiante.',
      );
      return;
    }
    final String stamp = DateTime.now().microsecondsSinceEpoch.toString();
    final List<StudyTask> created = plan.items
        .asMap()
        .entries
        .map(
          (MapEntry<int, AiPlanItem> entry) => StudyTask(
            id: 'ai-$stamp-${entry.key}',
            title: 'Créneau IA · ${entry.value.task.title}',
            course: entry.value.task.course,
            due: entry.value.slot,
            priority: entry.value.task.priority,
            ownerId: data.currentUser!.id,
            isAiPlanned: true,
          ),
        )
        .toList();
    data.addTasks(created);
    setState(() {
      final int index = _messages.indexWhere(
        (AiMessage item) => item.id == message.id,
      );
      if (index >= 0) {
        _messages[index] = message.copyWith(planApplied: true);
      }
    });
    showAppSnackBar(
      context,
      '${created.length} créneau${created.length > 1 ? 'x' : ''} '
      'ajouté${created.length > 1 ? 's' : ''} au planning.',
    );
  }

  Future<void> _openEvent(CampusEvent event) async {
    final Object? result = await Navigator.pushNamed(
      context,
      Routes.eventDetail,
      arguments: event,
    );
    if (!mounted) return;
    if (result is CampusEvent) {
      CampusDataScope.of(context)
          .setEventFavorite(result.id, result.isFavorite);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          _buildHeader(theme),
          Expanded(child: _buildConversation(theme)),
          _buildComposer(theme),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    final bool canPop = Navigator.canPop(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            theme.colorScheme.primary,
            theme.colorScheme.tertiary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Row(
              children: <Widget>[
                if (canPop)
                  IconButton(
                    tooltip: 'Retour',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  )
                else
                  const SizedBox(width: 4),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: const Icon(Icons.auto_awesome, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'CampusBuddy AI',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _service.isRemote
                            ? 'Backend IA configuré · données validées'
                            : 'Analyse locale · aucune donnée envoyée',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Nouvelle conversation',
                  onPressed: _resetConversation,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConversation(ThemeData theme) {
    final int itemCount = _messages.length + (_isGenerating ? 1 : 0);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView.builder(
          controller: _scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          itemCount: itemCount,
          itemBuilder: (BuildContext context, int index) {
            if (index >= _messages.length) {
              return const _TypingBubble();
            }
            final AiMessage message = _messages[index];
            return AiChatBubble(
              message: message,
              onOpenEvent: _openEvent,
              onApplyPlan: _applyPlan,
              onRetry: message.isError ? _retry : null,
              onSuggestionTap: message.isUser
                  ? null
                  : (String suggestion) => _send(suggestion),
            );
          },
        ),
      ),
    );
  }

  Widget _buildComposer(ThemeData theme) {
    final bool canSend =
        !_isGenerating && _inputController.text.trim().isNotEmpty;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      focusNode: _inputFocus,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Posez votre question à CampusBuddy AI…',
                        prefixIcon: Icon(Icons.chat_bubble_outline),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Envoyer la question',
                    onPressed: canSend ? _send : null,
                    iconSize: 22,
                    icon: const Icon(Icons.arrow_upward_rounded),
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

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 16,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.auto_awesome,
              size: 18,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(5),
                  bottomRight: Radius.circular(18),
                ),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.45,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Analyse des données CampusBuddy…',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
