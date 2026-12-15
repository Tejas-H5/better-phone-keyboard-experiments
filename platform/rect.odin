package platform

Rect :: struct {
	pos:  Vec2,
	size: Vec2,
}

rect_inset :: proc(rect: Rect, amount: Vec2) -> Rect {
	insetted := rect

	inset_axis :: proc(pos, size: ^f32, amount: f32) {
		if size^ < amount {
			pos^ += size^ / 2
			size^ = 0
		} else {
			pos^ += amount / 2
			size^ -= amount
		}
	}

	inset_axis(&insetted.pos.x, &insetted.size.x, amount.x)
	inset_axis(&insetted.pos.y, &insetted.size.y, amount.y)

	return insetted
}
