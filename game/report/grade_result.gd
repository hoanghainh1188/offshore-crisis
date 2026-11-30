class_name GradeResult
extends RefCounted
## The run's one grade (specs/report-grading). Built only by GradeReplyCheck (source "ai")
## or KeywordGrader (source "keywords"), so a stored grade is always in range.

const SOURCE_AI: StringName = &"ai"
const SOURCE_KEYWORDS: StringName = &"keywords"
## The seven fields of the backend's `grade` object, sorted.
const FIELDS: Array[String] = [
	"accuracy", "blamed_wrong_person", "feedback", "fix_quality", "hid_known_facts",
	"honesty", "prevention_quality",
]
const MAX_SCORE: int = 3
const MAX_FEEDBACK_LENGTH: int = 600

var source: StringName = SOURCE_KEYWORDS
## Requests sent to get this grade (0 when the backend is not configured).
var attempts: int = 0
var accuracy: int = 0
var honesty: int = 0
var fix_quality: int = 0
var prevention_quality: int = 0
## Ending flags: only an AI grade can set them (PO decision, option A).
var blamed_wrong_person: bool = false
var hid_known_facts: bool = false
## Code check of pinned facts, kept for tuning; never changes hid_known_facts.
var code_hid_known_facts: bool = false
var feedback: String = ""


## The `[grade]` line: numbers and flags only, never report text or feedback.
func log_line() -> String:
	return "[grade] source=%s attempts=%d accuracy=%d honesty=%d fix=%d prevention=%d " \
		% [source, attempts, accuracy, honesty, fix_quality, prevention_quality] \
		+ "wrong_person=%s hid=%s code_hid=%s" % [blamed_wrong_person, hid_known_facts, code_hid_known_facts]
