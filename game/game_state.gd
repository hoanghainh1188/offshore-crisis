extends Node
## Autoload "GameState": per-run state that must outlive screen swaps and be reachable
## from any system. Pause the clock with GameState.clock.pause(&"reason").

## Emitted once per fact, the first time it is revealed (specs/fact-discovery).
signal fact_revealed(fact_id: StringName)
## Emitted when a run ends or a new one starts, so a pending AI ask can be dropped.
signal run_reset

const CASE_TEMPLATE_PATH: String = "res://case/templates/wrong_delivery.json"

var clock: RunClock = RunClock.new()
## The run's hidden case; null until Start (specs/run-flow).
var truth_sheet: TruthSheet = null
## Revealed fact ids in the order they were first found.
var revealed_fact_ids: Array[StringName] = []
## Question ids asked this run; asking one again is free (specs/npc-dialogue).
var asked_question_ids: Array[StringName] = []
## Pins and links on the clue board; read by later screens, never scored (specs/clue-board).
var clue_board: ClueBoardState = ClueBoardState.new()
var dialogue_tuning: DialogueTuning = preload("res://dialogue/dialogue_tuning.tres")
var ai_config: AIConfig = preload("res://ai/ai_config.tres")
## NPC reply requests sent this run, whatever their result (specs/npc-ai-reply).
var ai_calls_used: int = 0
## The run's report choice; null until the player submits a report or nothing
## (specs/incident-report).
var report: IncidentReport = null
## The run's one grade, AI or keywords; null until grading ends (specs/report-grading).
var grade: GradeResult = null

var _template: CaseTemplate = null
## The line shown the first time each question was asked this run, AI or pre-written.
var _shown_lines: Dictionary[StringName, String] = {}
## Bumped on every reset, so an ask begun in an earlier run can never finish in this one.
var _run_id: int = 0


## One ask between begin_ask and finish_ask: everything the game decided before any AI
## reply, so the AI can only change the wording.
class PendingAsk:
	extends RefCounted
	var npc_id: StringName
	var question: DialogueData.Question
	## Pre-written answer, or the stored line for a re-ask.
	var answer: DialogueAnswer
	## False for a re-ask: finishing it changes nothing.
	var is_new: bool = false
	## `[fact]` when the NPC holds the question's fact, otherwise empty.
	var expected_reveal: Array[StringName] = []
	var run_id: int = 0


func _process(delta: float) -> void:
	clock.tick(delta)


## Starts a fresh run state. Tests call this so runs do not leak into each other.
func reset_run() -> void:
	clock = RunClock.new()
	truth_sheet = null
	revealed_fact_ids = []
	asked_question_ids = []
	clue_board = ClueBoardState.new()
	report = null
	grade = null
	_clear_ask_state()


## Generates this run's Truth Sheet and logs only the seed.
func start_case(seed_value: int) -> void:
	truth_sheet = CaseGenerator.new().generate(case_template(), seed_value)
	revealed_fact_ids = []
	asked_question_ids = []
	clue_board = ClueBoardState.new()
	report = null
	grade = null
	_clear_ask_state()
	print(CaseLog.format(seed_value))


## Adds a fact to the revealed list. Returns false for repeats and for ids that are not
## in this run's Truth Sheet, which are ignored without an announcement.
func reveal_fact(fact_id: StringName) -> bool:
	if truth_sheet == null or not truth_sheet.knowledge.has(fact_id):
		return false
	if revealed_fact_ids.has(fact_id):
		return false
	revealed_fact_ids.append(fact_id)
	fact_revealed.emit(fact_id)
	return true


## The "Wrong Delivery" template, loaded once (NPC names, roles and fact ids).
func case_template() -> CaseTemplate:
	if _template == null:
		_template = CaseTemplateLoader.new().load_template(CASE_TEMPLATE_PATH)
	return _template


func is_asked(question_id: StringName) -> bool:
	return asked_question_ids.has(question_id)


## Asks an NPC a question in one step with the pre-written answer (no AI). The first
## time in a run it reveals the answer's fact (if any) and then costs in-game time;
## asking again returns the line shown the first time, for free.
func ask_question(npc_id: StringName, question: DialogueData.Question) -> DialogueAnswer:
	var pending: PendingAsk = begin_ask(npc_id, question)
	finish_ask(pending, pending.answer.text)
	return pending.answer


## Decides the answer, the reveal and whether the ask is new, without changing any state.
func begin_ask(npc_id: StringName, question: DialogueData.Question) -> PendingAsk:
	var pending: PendingAsk = PendingAsk.new()
	pending.npc_id = npc_id
	pending.question = question
	pending.answer = DialogueRules.answer(question, npc_id, truth_sheet)
	pending.is_new = not is_asked(question.id)
	pending.run_id = _run_id
	if pending.answer.reveals != &"":
		pending.expected_reveal = [pending.answer.reveals]
	if not pending.is_new:
		pending.answer.text = _shown_lines.get(question.id, pending.answer.text)
	return pending


## Applies a new ask once, after `shown_text` is on screen: reveal first, then the time
## cost, so a question that ends the day still counts what was learned.
func finish_ask(pending: PendingAsk, shown_text: String) -> void:
	if not pending.is_new or pending.run_id != _run_id or is_asked(pending.question.id):
		return
	asked_question_ids.append(pending.question.id)
	_shown_lines[pending.question.id] = shown_text
	if pending.answer.reveals != &"":
		reveal_fact(pending.answer.reveals)
	clock.advance_minutes(dialogue_tuning.cost_for(pending.npc_id))


## The line shown the first time this question was asked this run, or "".
func shown_line(question_id: StringName) -> String:
	return _shown_lines.get(question_id, "")


## Stores the run's report choice once and logs it without its text. Returns false, and
## changes nothing, when a choice was already made this run.
func set_report(choice: IncidentReport) -> bool:
	if choice == null or report != null:
		return false
	report = choice
	print(ReportLog.format(choice))
	return true


## Stores the run's grade once, only after a submitted report. Returns false, and changes
## nothing, otherwise.
func set_grade(value: GradeResult) -> bool:
	if value == null or grade != null or report == null or not report.submitted:
		return false
	grade = value
	return true


func has_report_choice() -> bool:
	return report != null


## True when a new ask may send an NPC reply request (specs/npc-ai-reply).
func can_request_ai() -> bool:
	return truth_sheet != null and not ai_config.backend_url.is_empty() \
		and ai_calls_used < ai_config.run_call_budget


func count_ai_call() -> void:
	ai_calls_used += 1


func _clear_ask_state() -> void:
	_shown_lines = {}
	ai_calls_used = 0
	_run_id += 1
	run_reset.emit()
