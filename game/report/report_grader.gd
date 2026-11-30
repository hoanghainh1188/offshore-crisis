class_name ReportGrader
extends Node
## Gets one grade for the run's submitted report (specs/report-grading): sends the request,
## checks the reply itself, retries once, falls back to keywords, stores the grade in
## GameState and says so by signal. A child of Run, not an Autoload.

## Emitted once, after the grade is stored in GameState.
signal grade_ready(grade: GradeResult)
## Every `[grade]` line, also printed. Never report text or feedback.
signal logged(line: String)

## Hard cap per run, separate from the NPC call budget (GDD §13).
const MAX_ATTEMPTS: int = 2

static var _keywords: GradeKeywords = null

var _report: IncidentReport = null
var _body: Dictionary = {}
var _attempts: int = 0
## Id of the request in flight; 0 when none.
var _request_id: int = 0


func _ready() -> void:
	AIClient.grade_report_finished.connect(_on_grade_report_finished)
	GameState.run_reset.connect(_on_run_reset)


func _exit_tree() -> void:
	_drop()


## Starts grading the run's report. Does nothing for "no report".
func start(report: IncidentReport) -> void:
	if report == null or not report.submitted or _report != null:
		return
	_report = report
	_body = GradeRequest.build(GameState.truth_sheet, GameState.revealed_fact_ids,
		GameState.clue_board, report)
	if GameState.ai_config.grade_url.is_empty():
		_store(_keyword_grade())
		return
	_send()


func is_pending() -> bool:
	return _request_id != 0


func _send() -> void:
	_attempts += 1
	_request_id = AIClient.send_grade_report(GameState.ai_config.grade_url, _body,
		GameState.ai_config.grade_timeout_seconds)


func _on_grade_report_finished(request_id: int, response: AIResponse) -> void:
	# A result for an earlier run or a dropped request changes nothing and sends nothing.
	if request_id == 0 or request_id != _request_id:
		return
	_request_id = 0
	var reason: String = GradeReplyCheck.failure_reason(response)
	if reason.is_empty():
		var grade: GradeResult = GradeReplyCheck.check(response)
		grade.code_hid_known_facts = HiddenFactCheck.check(GameState.truth_sheet,
			GameState.clue_board.pinned_ids(), _report, keywords())
		_store(grade)
		return
	_log("[grade] attempt %d failed reason=%s" % [_attempts, reason])
	if _attempts < MAX_ATTEMPTS and _is_retryable(reason):
		_send()
	else:
		_store(_keyword_grade())


## A 4xx means the same body would be rejected again (this covers a 429 from the rate rule).
static func _is_retryable(reason: String) -> bool:
	return not reason.begins_with("http_4")


func _keyword_grade() -> GradeResult:
	return KeywordGrader.score(GameState.truth_sheet, GameState.clue_board.pinned_ids(), _report,
		keywords())


func _store(grade: GradeResult) -> void:
	grade.attempts = _attempts
	if not GameState.set_grade(grade):
		return
	_log(grade.log_line())
	grade_ready.emit(grade)


func _on_run_reset() -> void:
	_drop()
	_report = null


func _drop() -> void:
	if _request_id != 0:
		AIClient.cancel(_request_id)
		_request_id = 0


func _log(line: String) -> void:
	print(line)
	logged.emit(line)


## Loaded once. GUT checks the shipped file; if it still fails to load, grading goes on with
## no keywords (zero keyword scores) so the player is never stuck waiting for a grade.
static func keywords() -> GradeKeywords:
	if _keywords == null:
		_keywords = load_keywords(GradeKeywords.DEFAULT_PATH)
	return _keywords


static func load_keywords(path: String) -> GradeKeywords:
	var loaded: GradeKeywords = GradeKeywords.load_from(path)
	return loaded if loaded != null else GradeKeywords.new()
