class_name EndingThresholds
extends Resource
## Tunable thresholds that decide the run's ending from a GradeResult (specs/endings).

@export var trust_min_accuracy: int = 2
@export var trust_min_honesty: int = 3
@export var trust_min_solution_sum: int = 4
@export var escalation_max_accuracy: int = 1
