extends RefCounted
## Tutorial (graph practice) steps and help texts (T1, 2026-10-11 user decisions:
## free graph + 10 basic families from the constant + 2 applied steps, all open).
## Every step is built (T2/T3); `ready` gates a step still in progress; `scene` is its
## Stage, run in the puzzle editor (practice steps must stay in card order).

const STEPS: Array[Dictionary] = [
	{"id": "free", "title": "자유 그래프", "form": "y = f(x) 여러 개", "ready": true},
	{"id": "constant", "title": "상수 함수", "form": "y = c", "ready": true, "scene": "res://stages/tutorial/t_constant.tscn"},
	{"id": "linear", "title": "일차 함수", "form": "y = ax + b", "ready": true, "scene": "res://stages/tutorial/t_linear.tscn"},
	{"id": "quadratic", "title": "이차 함수", "form": "y = a(x - p)^2 + q", "ready": true, "scene": "res://stages/tutorial/t_quadratic.tscn"},
	{"id": "abs", "title": "절댓값 함수", "form": "y = a·abs(x - p) + q", "ready": true, "scene": "res://stages/tutorial/t_abs.tscn"},
	{"id": "sqrt", "title": "제곱근 함수", "form": "y = a·sqrt(x - p)", "ready": true, "scene": "res://stages/tutorial/t_sqrt.tscn"},
	{"id": "exp", "title": "지수 함수", "form": "y = a·exp(bx)", "ready": true, "scene": "res://stages/tutorial/t_exp.tscn"},
	{"id": "log", "title": "로그 함수", "form": "y = a·log(x - p)", "ready": true, "scene": "res://stages/tutorial/t_log.tscn"},
	{"id": "sin", "title": "사인 함수", "form": "y = a·sin(bx)", "ready": true, "scene": "res://stages/tutorial/t_sin.tscn"},
	{"id": "cos", "title": "코사인 함수", "form": "y = a·cos(bx)", "ready": true, "scene": "res://stages/tutorial/t_cos.tscn"},
	{"id": "tan", "title": "탄젠트 함수", "form": "y = a·tan(bx)", "ready": true, "scene": "res://stages/tutorial/t_tan.tscn"},
	{"id": "shift", "title": "평행이동", "form": "y = f(x - p) + q", "ready": true, "scene": "res://stages/tutorial/t_shift.tscn"},
	{"id": "domain", "title": "x 범위 자르기", "form": "x 최소 ~ 최대", "ready": true, "scene": "res://stages/tutorial/t_domain.tscn"},
]

## Free graph help: every function it accepts, one line each.
const FUNCTION_HELP: Array[Array] = [
	["+ - * / ^", "사칙연산 · 거듭제곱 (x^2, x^(1/2))"],
	["2x · 3(x+1)", "곱셈 * 생략 가능"],
	["pi · e", "상수 3.14… · 2.71…"],
	["sin(x)", "사인 · 물결 (주기 2π)"],
	["cos(x)", "코사인 · sin을 옆으로 민 물결"],
	["tan(x)", "탄젠트 · 끊어지며 솟는 곡선"],
	["sec(x)", "시컨트 = 1 / cos(x)"],
	["csc(x)", "코시컨트 = 1 / sin(x)"],
	["cot(x)", "코탄젠트 = cos(x) / sin(x)"],
	["asin(x)", "아크사인 · sin의 역함수 (-1 ≤ x ≤ 1)"],
	["acos(x)", "아크코사인 · cos의 역함수 (-1 ≤ x ≤ 1)"],
	["atan(x)", "아크탄젠트 · tan의 역함수"],
	["sqrt(x)", "제곱근 √x (x ≥ 0)"],
	["cbrt(x)", "세제곱근 ∛x (음수도 가능)"],
	["abs(x)", "절댓값 |x| · V자"],
	["exp(x)", "e 지수함수 eˣ"],
	["log(x) · ln(x)", "자연로그 (밑 e, x > 0)"],
	["log10(x)", "상용로그 (밑 10, x > 0)"],
	["floor(x)", "내림 · 계단 (x 이하 정수)"],
	["ceil(x)", "올림 · 계단 (x 이상 정수)"],
	["round(x)", "반올림 · 가까운 정수"],
	["sign(x)", "부호 · 음수 -1, 0, 양수 1"],
]
