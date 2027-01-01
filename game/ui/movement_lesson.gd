extends RefCounted

const STEPS := {
	Vector2.UP: "[W]  Пройдите вперёд",
	Vector2.LEFT: "[A]  Шагните влево",
	Vector2.DOWN: "[S]  Отойдите назад",
	Vector2.RIGHT: "[D]  Шагните вправо",
}
var remaining := STEPS.keys()


func done() -> bool:
	return remaining.is_empty()


func record(axis: Vector2, motion: Vector3):
	for direction in STEPS:
		if axis.dot(direction)>0 and Vector2(motion.x,motion.z).dot(direction)>0.001:
			remaining.erase(direction)


func hint(near_home: bool) -> String:
	if done():
		return "Дом механика\n[E]  Откройте дом" if near_home else "Дом механика\nПодойдите к двери по стрелке\n[E]  Взаимодействовать"
	return "Движение   •   %d/4\n%s\nW A S D  •  [E] у дома" % [4-remaining.size(),STEPS[remaining.front()]]
